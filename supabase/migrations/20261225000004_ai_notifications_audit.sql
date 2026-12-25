-- Phase 2, migration 04: derived data, AI, notifications, devices, audit.
-- reports / ai_insights are derived caches, never the source of truth
-- (plan ch.2) and are written by the backend only (see RLS, migration 06).
-- audit_logs is append-only and backend-written.

-- reports ----------------------------------------------------------------------
-- App: ReportPeriod { weekly, monthly, yearly }.
create table public.reports (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  period       text not null check (period in ('weekly', 'monthly', 'yearly')),
  period_start date not null,
  totals       jsonb not null default '{}'::jsonb,
  generated_at timestamptz not null default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (user_id, period, period_start)
);

create trigger reports_set_updated_at
  before update on public.reports
  for each row execute function public.set_updated_at();

-- ai_insights ------------------------------------------------------------------
-- evidence holds the transaction IDs + figures shown to the user so every
-- AI claim is traceable to recorded data.
create table public.ai_insights (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  kind       text not null check (length(trim(kind)) > 0),
  summary    text not null,
  evidence   jsonb not null default '{}'::jsonb,
  model      text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index ai_insights_user_created_idx
  on public.ai_insights (user_id, created_at desc);

create trigger ai_insights_set_updated_at
  before update on public.ai_insights
  for each row execute function public.set_updated_at();

-- ai_chat_messages ---------------------------------------------------------------
-- Retention policy required before launch (plan ch.2): decide how long chat
-- history is kept and document it in the privacy policy.
create table public.ai_chat_messages (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  role       text not null check (role in ('user', 'assistant')),
  content    text not null check (length(trim(content)) > 0),
  evidence   jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index ai_chat_messages_user_created_idx
  on public.ai_chat_messages (user_id, created_at desc);

create trigger ai_chat_messages_set_updated_at
  before update on public.ai_chat_messages
  for each row execute function public.set_updated_at();

-- notifications ------------------------------------------------------------------
-- Created by the backend (bill/budget/goal alerts); users read, mark read,
-- and delete their own. No user INSERT policy (migration 06).
create table public.notifications (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  kind          text not null check (length(trim(kind)) > 0),
  title         text not null,
  body          text not null default '',
  scheduled_for timestamptz,
  sent_at       timestamptz,
  read_at       timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index notifications_user_scheduled_idx
  on public.notifications (user_id, scheduled_for);
create index notifications_user_unread_idx
  on public.notifications (user_id, created_at desc) where read_at is null;

create trigger notifications_set_updated_at
  before update on public.notifications
  for each row execute function public.set_updated_at();

-- user_devices -------------------------------------------------------------------
-- Only used once push notifications are approved/connected; the table is
-- created now so the schema is complete. push_token is a device token,
-- not a secret credential, but treat rows as private user data.
create table public.user_devices (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  platform     text not null check (platform in ('android', 'ios', 'web')),
  push_token   text not null check (length(trim(push_token)) > 0),
  last_seen_at timestamptz not null default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  unique (user_id, push_token)
);

create index user_devices_user_idx on public.user_devices (user_id);

create trigger user_devices_set_updated_at
  before update on public.user_devices
  for each row execute function public.set_updated_at();

-- audit_logs ---------------------------------------------------------------------
-- Append-only, backend-written (service role). user_id is nullable for
-- system events and ON DELETE SET NULL so the audit trail survives account
-- deletion in anonymised form (confirm retention wording in privacy policy).
-- entity_id is a plain uuid (not an FK) because it can point at any table.
create table public.audit_logs (
  id         bigint generated always as identity primary key,
  user_id    uuid references auth.users (id) on delete set null,
  action     text not null check (length(trim(action)) > 0),
  entity     text,
  entity_id  uuid,
  metadata   jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index audit_logs_user_created_idx
  on public.audit_logs (user_id, created_at desc);
create index audit_logs_entity_idx
  on public.audit_logs (entity, entity_id);
