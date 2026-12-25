-- Phase 2, migration 05: subscription reference + entitlement tables.
-- Tiers: Free / Premium Monthly / Premium Annual (seeded in migration 07).
-- NO prices are stored here: the app stores own pricing and RevenueCat
-- offerings are the display source (plan ch.5). Prices are placeholders
-- until Ahmed approves final pricing; never invent them.
--
-- Write model (plan ch.2/5): RevenueCat webhook -> Supabase Edge Function
-- (service role) -> subscription_events (idempotent) + user_entitlements
-- upsert. Users can read their own entitlement but can never write it;
-- enforced by grants + RLS in migration 06.

-- subscription_plans: public reference data ------------------------------------
create table public.subscription_plans (
  id                     text primary key
                           check (id in ('free', 'premium_monthly',
                                         'premium_annual')),
  display_name           text not null,
  -- RevenueCat entitlement identifier this plan grants; NULL for Free.
  -- The app's single premium entitlement id is 'premium'
  -- (AppConfig.premiumEntitlementId).
  revenuecat_entitlement text,
  is_active              boolean not null default true,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

create trigger subscription_plans_set_updated_at
  before update on public.subscription_plans
  for each row execute function public.set_updated_at();

-- user_entitlements: backend-written, user-readable ------------------------------
create table public.user_entitlements (
  user_id                 uuid not null
                            references auth.users (id) on delete cascade,
  entitlement             text not null default 'premium',
  product_id              text,
  store                   text check (store in ('app_store', 'play_store',
                                                 'stripe', 'promotional')),
  status                  text not null
                            check (status in ('active', 'cancelled', 'expired',
                                              'billing_issue', 'grace')),
  expires_at              timestamptz,
  -- RevenueCat app user ID = Supabase user UUID (plan ch.5); stored as text
  -- because RevenueCat treats it as an opaque string.
  revenuecat_app_user_id  text,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now(),
  primary key (user_id, entitlement)
);

create index user_entitlements_status_idx
  on public.user_entitlements (status, expires_at);

create trigger user_entitlements_set_updated_at
  before update on public.user_entitlements
  for each row execute function public.set_updated_at();

-- subscription_events: raw webhook log, idempotent -------------------------------
-- user_id nullable: a webhook may arrive for an unknown/unlinked
-- RevenueCat user; store it anyway and reconcile later.
create table public.subscription_events (
  id                  uuid primary key default gen_random_uuid(),
  revenuecat_event_id text not null unique,
  user_id             uuid references auth.users (id) on delete set null,
  type                text not null check (length(trim(type)) > 0),
  payload             jsonb not null default '{}'::jsonb,
  received_at         timestamptz not null default now(),
  processed_at        timestamptz,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create index subscription_events_user_received_idx
  on public.subscription_events (user_id, received_at desc);

create trigger subscription_events_set_updated_at
  before update on public.subscription_events
  for each row execute function public.set_updated_at();
