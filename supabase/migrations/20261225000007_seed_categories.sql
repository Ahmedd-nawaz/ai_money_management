-- Phase 2, migration 07: seed reference data.
-- System categories mirror kCategories in lib/core/models.dart exactly
-- (same names, same order). user_id NULL marks them as system defaults:
-- readable by everyone, writable by no user (migration 06). Salary and
-- Business are income; Transfer is its own kind; the rest are expense.
--
-- Inserts are idempotent (ON CONFLICT DO NOTHING against the partial
-- unique indexes from migration 02) so re-running this seed is safe.
-- Runs as the migration role (postgres/service role), which bypasses RLS;
-- that is the only way system rows can be created.

insert into public.categories (user_id, name, kind, sort_order) values
  (null, 'Food & Dining',    'expense',  10),
  (null, 'Groceries',        'expense',  20),
  (null, 'Transport',        'expense',  30),
  (null, 'Rent & Home',      'expense',  40),
  (null, 'Bills & Utilities','expense',  50),
  (null, 'Shopping',         'expense',  60),
  (null, 'Health',           'expense',  70),
  (null, 'Education',        'expense',  80),
  (null, 'Entertainment',    'expense',  90),
  (null, 'Travel',           'expense', 100),
  (null, 'Salary',           'income',  110),
  (null, 'Business',         'income',  120),
  (null, 'Transfer',         'transfer',130),
  (null, 'Other',            'expense', 140)
on conflict (name, kind) where user_id is null do nothing;

-- Subscription plans: ids/names match AppConfig.plans in
-- lib/app/config/app_config.dart. No prices here by design (stores own
-- pricing; final prices are not decided yet). 'premium' matches
-- AppConfig.premiumEntitlementId.
insert into public.subscription_plans
  (id, display_name, revenuecat_entitlement, is_active) values
  ('free',            'Free',            null,      true),
  ('premium_monthly', 'Premium Monthly', 'premium', true),
  ('premium_annual',  'Premium Annual',  'premium', true)
on conflict (id) do nothing;
