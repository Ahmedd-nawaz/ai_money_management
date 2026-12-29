// gemini-proxy Edge Function (Phase 17).
//
// The ONLY place the Gemini key exists: a server secret in this
// function's environment. The app never carries the key — it
// calls this function with the signed-in user's Supabase JWT.
// Guests never reach here (the app uses its on-device parser and
// invites them to sign in).
//
// Security rules that must never be weakened:
//   1. Verify JWT stays ON (the default) AND we re-verify with
//      auth.getUser(token): anon/no/bad token -> 401, no Gemini
//      call, no quota spent.
//   2. GEMINI_API_KEY comes only from the function secret env
//      (supabase secrets set ...). Never in the app/repo/chat.
//   3. Payload is strictly validated: size cap, known fields
//      only, operation allowlist, capped history/text/tokens.
//      Unknown or oversized fields are rejected, never forwarded.
//   4. Per-user daily limit (migration 17 ai_usage, atomic RPC).
//      If the table/RPC is missing the call still works but the
//      limit is not enforced — apply migration 17 first
//      (docs/PHASE_17_SETUP.md) so the limit is real.
//   5. Nothing user-written is logged: no prompt, no financial
//      text, no key. Only status/error codes.
//
// Deploy (free): see docs/PHASE_17_SETUP.md — migration 17 first,
// then `supabase secrets set GEMINI_API_KEY=...` in Ahmed's own
// terminal, then `supabase functions deploy gemini-proxy`.

import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const DAILY_LIMIT = 50;
const MAX_BODY_BYTES = 64_000;
const MAX_SYSTEM_CHARS = 20_000;
const MAX_CONTENTS = 41; // 20 history turns + the new message
const MAX_PART_CHARS = 16_000;
const MAX_OUTPUT_TOKENS = 2_000;
const DEFAULT_MODEL = "gemini-3.5-flash-lite";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function fail(code: string, status: number): Response {
  return json({ error: { code } }, status);
}

// Secret key, auto-provided to functions (same pattern as
// delete-account): prefer the legacy service-role JWT.
function secretKey(): string | undefined {
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (legacy) return legacy;
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
    if (typeof keys?.default === "string") return keys.default;
  } catch (_) {
    // No usable key.
  }
  return undefined;
}

type Payload = {
  operation: "ask" | "quick_add";
  systemInstruction: string;
  contents: Array<{
    role: "user" | "model";
    parts: Array<{ text: string }>;
  }>;
  generationConfig: {
    maxOutputTokens: number;
    responseMimeType?: string;
    responseSchema?: Record<string, unknown>;
  };
};

function isRecord(v: unknown): v is Record<string, unknown> {
  return typeof v === "object" && v !== null && !Array.isArray(v);
}

/// Strict schema validation. Returns null on any violation —
/// unknown fields, wrong types, or oversized values are rejected
/// outright instead of being silently forwarded to Gemini.
function validatePayload(body: unknown): Payload | null {
  if (!isRecord(body)) return null;
  const allowed = new Set([
    "operation",
    "systemInstruction",
    "contents",
    "generationConfig",
  ]);
  for (const key of Object.keys(body)) {
    if (!allowed.has(key)) return null;
  }
  const operation = body.operation;
  if (operation !== "ask" && operation !== "quick_add") return null;

  const systemInstruction = body.systemInstruction;
  if (
    typeof systemInstruction !== "string" ||
    systemInstruction.length === 0 ||
    systemInstruction.length > MAX_SYSTEM_CHARS
  ) {
    return null;
  }

  if (!Array.isArray(body.contents) || body.contents.length === 0 ||
    body.contents.length > MAX_CONTENTS) {
    return null;
  }
  const contents: Payload["contents"] = [];
  for (const item of body.contents) {
    if (!isRecord(item)) return null;
    for (const key of Object.keys(item)) {
      if (key !== "role" && key !== "parts") return null;
    }
    if (item.role !== "user" && item.role !== "model") return null;
    if (!Array.isArray(item.parts) || item.parts.length !== 1) return null;
    const part = item.parts[0];
    if (!isRecord(part)) return null;
    for (const key of Object.keys(part)) {
      if (key !== "text") return null;
    }
    if (
      typeof part.text !== "string" || part.text.length === 0 ||
      part.text.length > MAX_PART_CHARS
    ) {
      return null;
    }
    contents.push({ role: item.role, parts: [{ text: part.text }] });
  }

  if (!isRecord(body.generationConfig)) return null;
  const gc = body.generationConfig;
  for (const key of Object.keys(gc)) {
    if (
      key !== "maxOutputTokens" && key !== "responseMimeType" &&
      key !== "responseSchema"
    ) {
      return null;
    }
  }
  const maxOutputTokens = gc.maxOutputTokens;
  if (
    typeof maxOutputTokens !== "number" ||
    !Number.isInteger(maxOutputTokens) ||
    maxOutputTokens < 1 ||
    maxOutputTokens > MAX_OUTPUT_TOKENS
  ) {
    return null;
  }
  const generationConfig: Payload["generationConfig"] = { maxOutputTokens };
  if (gc.responseMimeType !== undefined) {
    if (gc.responseMimeType !== "application/json") return null;
    generationConfig.responseMimeType = gc.responseMimeType;
  }
  if (gc.responseSchema !== undefined) {
    if (!isRecord(gc.responseSchema)) return null;
    if (JSON.stringify(gc.responseSchema).length > 8_000) return null;
    generationConfig.responseSchema = gc.responseSchema;
  }

  return { operation, systemInstruction, contents, generationConfig };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return fail("invalid_payload", 405);
  }

  const url = Deno.env.get("SUPABASE_URL");
  const key = secretKey();
  const geminiKey = Deno.env.get("GEMINI_API_KEY");
  if (!url || !key || !geminiKey) {
    // Accurate, secret-free: the setup guide names the missing step.
    return fail("server_misconfigured", 503);
  }
  const model = Deno.env.get("GEMINI_MODEL") || DEFAULT_MODEL;

  const admin = createClient(url, key, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // Signed-in only: identify the caller from their token.
  const token = (req.headers.get("Authorization") ?? "").replace(
    /^Bearer\s+/i,
    "",
  );
  if (!token) return fail("unauthorized", 401);
  const { data: userData, error: userError } =
    await admin.auth.getUser(token);
  const user = userData?.user;
  if (userError || !user) return fail("unauthorized", 401);

  // Size cap before parsing.
  const raw = await req.text();
  if (raw.length > MAX_BODY_BYTES) return fail("invalid_payload", 400);
  let body: unknown;
  try {
    body = JSON.parse(raw);
  } catch (_) {
    return fail("invalid_payload", 400);
  }
  const payload = validatePayload(body);
  if (!payload) return fail("invalid_payload", 400);

  // Per-user daily limit, atomic increment (migration 17). If the
  // table/RPC is missing, allow the call but log it — the guide
  // applies the migration first, so this is only a safety net,
  // never a silent permanent state.
  const { data: newCount, error: usageError } = await admin.rpc(
    "increment_ai_usage",
    { p_user_id: user.id },
  );
  if (usageError) {
    console.error(
      `[gemini-proxy] ai_usage unavailable (code=${usageError.code ?? "unknown"}); ` +
        "apply migration 17 to enforce the daily limit",
    );
  } else if (typeof newCount === "number" && newCount > DAILY_LIMIT) {
    return fail("daily_limit_reached", 429);
  }

  // Server-side Gemini call. Key in the header, never in a URL
  // (query keys leak into logs), never returned to the client.
  let geminiResponse: Response;
  try {
    geminiResponse = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": geminiKey,
        },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{ text: payload.systemInstruction }],
          },
          contents: payload.contents,
          generationConfig: payload.generationConfig,
        }),
      },
    );
  } catch (_) {
    return fail("gemini_error", 502);
  }

  if (!geminiResponse.ok) {
    // Map to accurate codes; never forward Google's raw body
    // (it can echo request details) and never log the prompt.
    console.error(
      `[gemini-proxy] gemini status=${geminiResponse.status} operation=${payload.operation}`,
    );
    if (geminiResponse.status === 429) return fail("gemini_quota", 429);
    if (geminiResponse.status === 400) return fail("invalid_payload", 400);
    return fail("gemini_error", 502);
  }

  let data: unknown;
  try {
    data = await geminiResponse.json();
  } catch (_) {
    return fail("gemini_error", 502);
  }
  const record = isRecord(data) ? data : {};
  const feedback = isRecord(record.promptFeedback)
    ? record.promptFeedback
    : null;
  if (feedback?.blockReason) {
    return fail("safety_blocked", 422);
  }
  const candidates = Array.isArray(record.candidates)
    ? record.candidates
    : [];
  const first = candidates.length > 0 && isRecord(candidates[0])
    ? candidates[0]
    : null;
  if (
    first?.finishReason === "SAFETY" ||
    first?.finishReason === "PROHIBITED_CONTENT"
  ) {
    return fail("safety_blocked", 422);
  }
  const content = first && isRecord(first.content) ? first.content : null;
  const parts = content && Array.isArray(content.parts) ? content.parts : [];
  const text = parts
    .filter(isRecord)
    .map((p) => (typeof p.text === "string" ? p.text : ""))
    .join("");
  if (!text.trim()) return fail("gemini_error", 502);

  return json({
    text,
    usage: {
      count: typeof newCount === "number" ? newCount : null,
      dailyLimit: DAILY_LIMIT,
    },
  });
});
