-- Phase 17, migration 17: per-user daily AI usage counter for the
-- gemini-proxy Edge Function (server-side Gemini key, signed-in
-- only). The function increments this atomically before each
-- Gemini call and refuses past the daily limit, so one account
-- cannot drain the free-tier quota.
--
-- Idempotent: safe to run more than once. Apply FIRST, before
-- deploying the function — see docs/PHASE_17_SETUP.md (one paste:
-- supabase/apply_migration_17.sql). If this migration is missing,
-- the function still answers but cannot enforce the daily limit
-- (it logs the missing table server-side); apply it to turn the
-- limit on.

create table if not exists public.ai_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default (now() at time zone 'utc')::date,
  count integer not null default 0 check (count >= 0),
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;

-- Owner can read their own usage (e.g. a future "AI used today"
-- display). No client insert/update/delete: only the Edge
-- Function's service role writes, via the RPC below.
drop policy if exists "ai_usage_owner_read" on public.ai_usage;
create policy "ai_usage_owner_read"
  on public.ai_usage
  for select
  to authenticated
  using (auth.uid() = user_id);

grant select on public.ai_usage to authenticated;
grant select, insert, update, delete on public.ai_usage to service_role;

-- Atomic increment: returns the new count for (user, today UTC).
-- Security definer so the service role can call it regardless of
-- table grants; execute is revoked from everyone except
-- service_role, so app clients can never inflate/reset counts.
create or replace function public.increment_ai_usage(p_user_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  new_count integer;
begin
  insert into public.ai_usage (user_id, day, count)
  values (p_user_id, (now() at time zone 'utc')::date, 1)
  on conflict (user_id, day)
  do update set count = public.ai_usage.count + 1
  returning count into new_count;
  return new_count;
end;
$$;

revoke all on function public.increment_ai_usage(uuid) from public;
revoke all on function public.increment_ai_usage(uuid) from anon;
revoke all on function public.increment_ai_usage(uuid) from authenticated;
grant execute on function public.increment_ai_usage(uuid) to service_role;
