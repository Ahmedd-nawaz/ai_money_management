# Phase 11 — AI memory, mic fix, design audit, category colors

No dashboard work, no migration, nothing paid. Same run command
with all `--dart-define` values as Phase 10.

## What changed

1. **AI remembers the conversation.** Chat was already saved on
   the device, but the parse request never included history, so
   fragments lost their context. Now the last ~20 turns go to
   Gemini on every message (parse + questions), and the
   on-device parser keeps a pending intent: a person without an
   amount (or amount without a person) is remembered and the
   next short message completes it. Repeated fragments of an
   entry just added are acknowledged, never duplicated.
2. **Roman Urdu**: "rashid se hazar manga" = borrowed 1000 from
   Rashid. Amount words: hazar (1000), paanch sau (500), dhai
   hazar (2500), dedh hazar (1500), do hazar paanch sau (2500),
   bees hazar (20000), sawa lakh (125000).
3. **Mic**: dictated text clears on send and late speech results
   cannot refill the box.
4. **Insights category circle**: distinct stable color per
   category (supersedes the red ramp), legend matches.
5. **Design audit**: docs/DESIGN_AUDIT_PHASE11.md, worthwhile
   fixes implemented within the exact palettes.

## Test checklist

- Chat: "rashid se hazar manga" → auto-adds, Rashid 1,000 dene
  hain. Then "1000 liye hain" and "rashid se" → no duplicate,
  AI says it is already added.
- Chat: "rashid se udhar liye thay" → AI asks kitne; "hazar" →
  entry completes.
- Mic: dictate, send → box empty, stays empty.
- Insights: category circle has a different color per category,
  legend dots match, light + dark.
- Eyeball the design-audit fixes listed in the audit doc.
