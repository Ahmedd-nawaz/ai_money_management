// delete-account Edge Function (Phase 10).
//
// Deletes the CALLER's account and all of their data. Security
// rules that must never be weakened:
//   1. The user id comes from the verified JWT (auth.getUser),
//      NEVER from the request body — otherwise anyone could delete
//      anyone's account with the service-role key below.
//   2. The service-role/secret key lives only in this function's
//      environment (auto-provided by Supabase). It is never in the
//      app, the repo, or chat.
//   3. Keep "Verify JWT" ON for this function (the default).
//
// Deploy (free): Supabase Dashboard -> Edge Functions -> Deploy a
// new function -> name it exactly "delete-account" -> paste this
// file -> Deploy. Or: supabase functions deploy delete-account
// Full steps: docs/PHASE_10_SETUP.md.

import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// Secret key, auto-provided to functions. Prefer the legacy
// service-role JWT: it is the proven PostgREST/admin credential.
// Phase 10 fix (Ahmed): deletion failed at the FIRST table
// (khata_entries) — every row delete was being rejected, which
// points at the credential/grants, not FK order (khata_entries
// is already deleted before khata_people/accounts/transactions).
// Migration 11 also grants service_role explicitly on every
// owned table, in case default privileges did not.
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

// User-owned tables, children first so composite foreign keys with
// ON DELETE RESTRICT (transactions -> accounts, khata entries ->
// people) can never block the cascade. Every table also has
// user_id ... ON DELETE CASCADE from auth.users, so this explicit
// pass is belt-and-braces and also removes audit/subscription rows
// whose FK is ON DELETE SET NULL (they would otherwise survive
// anonymized). A missing table (migration not applied) is skipped.
const OWNED_TABLES: Array<[string, string]> = [
  ["ai_usage", "user_id"], // Phase 17 AI daily counter
  ["committee_payments", "user_id"],
  ["khata_commitments", "user_id"],
  ["committees", "user_id"],
  ["zakat_records", "user_id"],
  ["khata_entries", "user_id"],
  ["khata_people", "user_id"],
  ["goal_contributions", "user_id"],
  ["bills", "user_id"],
  ["recurring_transactions", "user_id"],
  ["budgets", "user_id"],
  ["goals", "user_id"],
  ["transactions", "user_id"],
  ["accounts", "user_id"],
  ["categories", "user_id"], // only the user's custom categories
  ["reports", "user_id"],
  ["ai_insights", "user_id"],
  ["ai_chat_messages", "user_id"],
  ["notifications", "user_id"],
  ["user_devices", "user_id"],
  ["audit_logs", "user_id"],
  ["user_entitlements", "user_id"],
  ["subscription_events", "user_id"],
  ["user_preferences", "user_id"],
  ["profiles", "id"],
];

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "Method not allowed." }, 405);
  }

  const url = Deno.env.get("SUPABASE_URL");
  const key = secretKey();
  if (!url || !key) {
    return json(
      { error: "Server is not configured for account deletion." },
      500,
    );
  }
  const admin = createClient(url, key, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // Identify the caller from their token. No token / bad token /
  // anon key only -> 401, nothing deleted.
  const token = (req.headers.get("Authorization") ?? "").replace(
    /^Bearer\s+/i,
    "",
  );
  if (!token) {
    return json({ error: "Sign in again to delete your account." }, 401);
  }
  const { data: userData, error: userError } =
    await admin.auth.getUser(token);
  const user = userData?.user;
  if (userError || !user) {
    return json({ error: "Sign in again to delete your account." }, 401);
  }

  // The app sends { confirm: true } after the user types DELETE.
  // Require it so a stray authenticated call cannot delete.
  let confirm = false;
  try {
    const body = await req.json();
    confirm = body?.confirm === true;
  } catch (_) {
    confirm = false;
  }
  if (!confirm) {
    return json({ error: "Deletion was not confirmed." }, 400);
  }

  // Delete owned rows first (dependency order above). If a real
  // delete fails, stop and report — the auth user still exists, so
  // the user can retry; nothing is half-claimed as success.
  for (const [table, column] of OWNED_TABLES) {
    const { error } = await admin.from(table).delete().eq(column, user.id);
    if (error) {
      // 42P01/PGRST205 = table does not exist (migration not
      // applied yet): nothing to delete there, keep going.
      if (error.code === "42P01" || error.code === "PGRST205") continue;
      // Accurate stage error: table + Postgres/PostgREST code, so
      // one screenshot identifies the cause. 42501 = permission
      // denied -> migration 11 grants were not applied.
      const hint = error.code === "42501"
        ? " Apply migration 11 (service-role grants) in the SQL editor, then retry."
        : "";
      return json(
        {
          error:
            `Could not delete your data (${table}, code ${error.code ?? "unknown"}).${hint}`,
          table,
          code: error.code ?? null,
        },
        500,
      );
    }
  }

  const { error: deleteError } = await admin.auth.admin.deleteUser(user.id);
  if (deleteError) {
    return json(
      { error: "Could not delete the account. Please try again." },
      deleteError.status ?? 500,
    );
  }

  return json({ deleted: true });
});
