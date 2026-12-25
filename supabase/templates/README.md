# Auth email templates (Phase 3)

Paste each HTML file into Supabase Dashboard → Authentication →
Emails → Templates (matching template + subject table in
`docs/PHASE_3_SETUP.md`, section D).

- Variables are Supabase's: `{{ .ConfirmationURL }}` (all),
  `{{ .OldEmail }}` / `{{ .NewEmail }}` (change email). Do not rename.
- Self-contained inline CSS; app palette (light background, deep-teal
  accent used once for the button, secondary text #666E77).
- Every template shows a copy-paste fallback link under the button.
- No financial data, no password requests, expiry + ignore-if-not-you
  wording on every email.
- Custom templates require custom SMTP on newer Free projects; see
  docs/PHASE_3_SETUP.md section B.
