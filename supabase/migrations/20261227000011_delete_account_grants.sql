-- Phase 10 fix, migration 11: service-role grants for account
-- deletion.
--
-- Ahmed's delete-account Edge Function failed at the first table
-- (khata_entries): row deletes were rejected. The function runs
-- as service_role, which bypasses RLS but still needs table
-- privileges; migration 10 granted only `authenticated`, and
-- default privileges do not cover every project setup. Grant
-- service_role explicitly on every user-owned table.
--
-- Idempotent: safe to run more than once. Apply in the Supabase
-- Dashboard SQL Editor, then redeploy the delete-account
-- function (docs/PHASE_10_FIXES.md).

grant select, delete on public.khata_entries to service_role;
grant select, delete on public.khata_people to service_role;
grant select, delete on public.goal_contributions to service_role;
grant select, delete on public.bills to service_role;
grant select, delete on public.recurring_transactions to service_role;
grant select, delete on public.budgets to service_role;
grant select, delete on public.goals to service_role;
grant select, delete on public.transactions to service_role;
grant select, delete on public.accounts to service_role;
grant select, delete on public.categories to service_role;
grant select, delete on public.reports to service_role;
grant select, delete on public.ai_insights to service_role;
grant select, delete on public.ai_chat_messages to service_role;
grant select, delete on public.notifications to service_role;
grant select, delete on public.user_devices to service_role;
grant select, delete on public.audit_logs to service_role;
grant select, delete on public.user_entitlements to service_role;
grant select, delete on public.subscription_events to service_role;
grant select, delete on public.user_preferences to service_role;
grant select, delete on public.profiles to service_role;
