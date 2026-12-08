-- ==========================================================================
-- FIXORA — Supabase database schema (v1)
-- How to use: Supabase dashboard → SQL Editor → New query → paste this whole
-- file → Run. It is safe to run once on a fresh project.
--
-- Covers the platform proposal: profiles for the four roles, professional
-- profiles and portfolios, hardware stores and products, jobs and quotes,
-- messaging, digital mini-contracts, payments and milestones, reviews,
-- notifications, verification, reports and disputes, and an admin audit log.
--
-- Security: Row Level Security (RLS) is ON for every table. The anon key can
-- only read public marketplace data; everything else needs a signed-in user,
-- and people can only change their own rows. Admins can see everything.
-- Card details are NEVER stored here: the payment provider keeps them.
-- ==========================================================================

create extension if not exists pgcrypto;

-- --------------------------------------------------------------------------
-- 1. ENUMS
-- --------------------------------------------------------------------------
create type public.user_role           as enum ('client', 'professional', 'store', 'admin');
create type public.verification_status as enum ('unverified', 'pending', 'verified', 'rejected');
create type public.job_status          as enum ('draft', 'open', 'in_progress', 'completed', 'cancelled');
create type public.application_status  as enum ('submitted', 'shortlisted', 'accepted', 'declined', 'withdrawn');
create type public.agreement_status    as enum ('draft', 'sent', 'accepted', 'declined', 'superseded', 'cancelled');
create type public.payment_status      as enum ('pending', 'paid', 'in_progress', 'completed', 'refund_requested', 'refunded', 'disputed', 'failed');
create type public.order_status        as enum ('pending', 'paid', 'ready', 'out_for_delivery', 'collected', 'delivered', 'cancelled');
create type public.fulfilment_type     as enum ('delivery', 'collection');
create type public.report_status       as enum ('open', 'reviewing', 'resolved', 'dismissed');

-- --------------------------------------------------------------------------
-- 2. HELPERS
-- --------------------------------------------------------------------------
-- Keeps updated_at current on every UPDATE
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- --------------------------------------------------------------------------
-- 3. PEOPLE
-- --------------------------------------------------------------------------
-- One row per signed-up user (created automatically from auth.users, see section 9)
create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  role          public.user_role not null default 'client',
  full_name     text not null default '',
  phone         text,
  avatar_url    text,
  city          text,
  province      text,
  verification  public.verification_status not null default 'unverified',
  is_suspended  boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- True when the signed-in user is an admin (SECURITY DEFINER so RLS policies can call it without recursion)
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- Trade categories (Builders, Electricians, ...)
create table public.categories (
  id          smallint generated always as identity primary key,
  slug        text unique not null,
  name        text not null,
  sort_order  smallint not null default 0
);

-- Extra details for construction professionals
create table public.professional_profiles (
  id                uuid primary key references public.profiles (id) on delete cascade,
  business_name     text,
  bio               text,
  years_experience  smallint check (years_experience between 0 and 80),
  service_areas     text[] not null default '{}',
  skills            text[] not null default '{}',
  hourly_rate       numeric(10,2) check (hourly_rate >= 0),
  is_available      boolean not null default true,
  is_premium        boolean not null default false,
  rating_avg        numeric(3,2) not null default 0,
  rating_count      integer not null default 0,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create table public.professional_categories (
  professional_id  uuid references public.professional_profiles (id) on delete cascade,
  category_id      smallint references public.categories (id) on delete cascade,
  primary key (professional_id, category_id)
);

-- Completed work shown on a professional's profile
create table public.portfolio_items (
  id               uuid primary key default gen_random_uuid(),
  professional_id  uuid not null references public.professional_profiles (id) on delete cascade,
  title            text not null,
  description      text,
  image_urls       text[] not null default '{}',
  completed_on     date,
  created_at       timestamptz not null default now()
);

-- Clients can save professionals they like
create table public.saved_professionals (
  client_id        uuid references public.profiles (id) on delete cascade,
  professional_id  uuid references public.professional_profiles (id) on delete cascade,
  created_at       timestamptz not null default now(),
  primary key (client_id, professional_id)
);

-- --------------------------------------------------------------------------
-- 4. HARDWARE STORES
-- --------------------------------------------------------------------------
create table public.stores (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid not null references public.profiles (id) on delete cascade,
  name             text not null,
  description      text,
  logo_url         text,
  address          text,
  city             text,
  province         text,
  offers_delivery  boolean not null default false,
  offers_collection boolean not null default true,
  is_premium       boolean not null default false,
  rating_avg       numeric(3,2) not null default 0,
  rating_count     integer not null default 0,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create table public.products (
  id           uuid primary key default gen_random_uuid(),
  store_id     uuid not null references public.stores (id) on delete cascade,
  name         text not null,
  category     text,
  description  text,
  price        numeric(12,2) not null check (price >= 0),
  deal_price   numeric(12,2) check (deal_price >= 0),
  stock_qty    integer not null default 0 check (stock_qty >= 0),
  unit         text default 'each',
  image_urls   text[] not null default '{}',
  is_active    boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create table public.orders (
  id            uuid primary key default gen_random_uuid(),
  customer_id   uuid not null references public.profiles (id) on delete restrict,
  store_id      uuid not null references public.stores (id) on delete restrict,
  status        public.order_status not null default 'pending',
  fulfilment    public.fulfilment_type not null default 'collection',
  delivery_address text,
  total         numeric(12,2) not null default 0 check (total >= 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table public.order_items (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references public.orders (id) on delete cascade,
  product_id  uuid references public.products (id) on delete set null,
  name        text not null,                      -- copied at purchase time, so history survives product edits
  unit_price  numeric(12,2) not null check (unit_price >= 0),
  quantity    integer not null check (quantity > 0)
);

-- --------------------------------------------------------------------------
-- 5. JOBS AND QUOTES
-- --------------------------------------------------------------------------
create table public.jobs (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles (id) on delete cascade,
  category_id  smallint references public.categories (id),
  title        text not null,
  description  text not null,
  city         text,
  province     text,
  budget_min   numeric(12,2) check (budget_min >= 0),
  budget_max   numeric(12,2) check (budget_max >= 0),
  start_by     date,
  deadline     date,
  status       public.job_status not null default 'open',
  hired_professional_id uuid references public.professional_profiles (id),
  attachment_urls text[] not null default '{}',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  check (budget_max is null or budget_min is null or budget_max >= budget_min)
);

-- A professional's application / quotation for a job
create table public.job_applications (
  id               uuid primary key default gen_random_uuid(),
  job_id           uuid not null references public.jobs (id) on delete cascade,
  professional_id  uuid not null references public.professional_profiles (id) on delete cascade,
  cover_note       text,
  quote_amount     numeric(12,2) check (quote_amount >= 0),
  estimated_days   smallint check (estimated_days > 0),
  status           public.application_status not null default 'submitted',
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (job_id, professional_id)
);

-- --------------------------------------------------------------------------
-- 6. MESSAGING
-- --------------------------------------------------------------------------
-- A conversation between people, optionally tied to a job or an order
create table public.conversations (
  id          uuid primary key default gen_random_uuid(),
  job_id      uuid references public.jobs (id) on delete set null,
  order_id    uuid references public.orders (id) on delete set null,
  created_at  timestamptz not null default now()
);

create table public.conversation_members (
  conversation_id  uuid references public.conversations (id) on delete cascade,
  profile_id       uuid references public.profiles (id) on delete cascade,
  last_read_at     timestamptz,
  primary key (conversation_id, profile_id)
);

create table public.messages (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  sender_id        uuid not null references public.profiles (id) on delete cascade,
  body             text not null check (length(body) between 1 and 5000),
  attachment_urls  text[] not null default '{}',
  created_at       timestamptz not null default now()
);

-- True when the signed-in user is in the conversation
create or replace function public.is_conversation_member(conv uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.conversation_members where conversation_id = conv and profile_id = auth.uid());
$$;

-- --------------------------------------------------------------------------
-- 7. AGREEMENTS (digital mini-contracts) AND PAYMENTS
-- --------------------------------------------------------------------------
-- Each change creates a NEW version; accepted versions are never edited
create table public.agreements (
  id                   uuid primary key default gen_random_uuid(),
  job_id               uuid not null references public.jobs (id) on delete cascade,
  client_id            uuid not null references public.profiles (id),
  professional_id      uuid not null references public.professional_profiles (id),
  version              integer not null default 1,
  scope                text not null,
  total_price          numeric(12,2) not null check (total_price >= 0),
  start_date           date,
  end_date             date,
  responsibilities     text,
  cancellation_terms   text,
  status               public.agreement_status not null default 'draft',
  client_accepted_at        timestamptz,
  professional_accepted_at  timestamptz,
  created_at           timestamptz not null default now(),
  unique (job_id, version)
);

create table public.milestones (
  id            uuid primary key default gen_random_uuid(),
  agreement_id  uuid not null references public.agreements (id) on delete cascade,
  title         text not null,              -- e.g. Deposit, Mid-project, Final
  amount        numeric(12,2) not null check (amount >= 0),
  due_date      date,
  position      smallint not null default 1,
  status        public.payment_status not null default 'pending'
);

-- Payment records only (the provider handles the money and card data)
create table public.payments (
  id                 uuid primary key default gen_random_uuid(),
  payer_id           uuid not null references public.profiles (id),
  payee_id           uuid references public.profiles (id),
  milestone_id       uuid references public.milestones (id) on delete set null,
  order_id           uuid references public.orders (id) on delete set null,
  amount             numeric(12,2) not null check (amount >= 0),
  platform_fee       numeric(12,2) not null default 0 check (platform_fee >= 0),
  currency           char(3) not null default 'ZAR',
  status             public.payment_status not null default 'pending',
  provider           text,                 -- e.g. PayFast, Yoco, Paystack
  provider_reference text unique,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  check (milestone_id is not null or order_id is not null)
);

-- --------------------------------------------------------------------------
-- 8. TRUST AND SAFETY
-- --------------------------------------------------------------------------
-- Reviews can only be left on a completed job by its client (see policy)
create table public.reviews (
  id               uuid primary key default gen_random_uuid(),
  job_id           uuid references public.jobs (id) on delete set null,
  order_id         uuid references public.orders (id) on delete set null,
  reviewer_id      uuid not null references public.profiles (id) on delete cascade,
  professional_id  uuid references public.professional_profiles (id) on delete cascade,
  store_id         uuid references public.stores (id) on delete cascade,
  rating           smallint not null check (rating between 1 and 5),
  comment          text,
  is_hidden        boolean not null default false,   -- set by moderators
  created_at       timestamptz not null default now(),
  check (num_nonnulls(professional_id, store_id) = 1),
  unique (job_id, reviewer_id),
  unique (order_id, reviewer_id)
);

create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles (id) on delete cascade,
  type        text not null,          -- e.g. new_message, new_application, payment_update
  title       text not null,
  body        text,
  link        text,
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);

create table public.verification_requests (
  id            uuid primary key default gen_random_uuid(),
  profile_id    uuid not null references public.profiles (id) on delete cascade,
  document_urls text[] not null default '{}',   -- stored in a PRIVATE storage bucket
  notes         text,
  status        public.verification_status not null default 'pending',
  reviewed_by   uuid references public.profiles (id),
  reviewed_at   timestamptz,
  created_at    timestamptz not null default now()
);

-- Reports on users or listings, and disputes on jobs/payments
create table public.reports (
  id            uuid primary key default gen_random_uuid(),
  reporter_id   uuid not null references public.profiles (id) on delete cascade,
  is_dispute    boolean not null default false,
  job_id        uuid references public.jobs (id) on delete set null,
  payment_id    uuid references public.payments (id) on delete set null,
  target_profile_id uuid references public.profiles (id) on delete set null,
  target_product_id uuid references public.products (id) on delete set null,
  reason        text not null,
  details       text,
  status        public.report_status not null default 'open',
  resolution    text,
  resolved_by   uuid references public.profiles (id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- Every sensitive admin action is written here
create table public.audit_log (
  id          bigint generated always as identity primary key,
  actor_id    uuid references public.profiles (id),
  action      text not null,
  table_name  text,
  record_id   uuid,
  reason      text,
  details     jsonb,
  created_at  timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- 9. TRIGGERS
-- --------------------------------------------------------------------------
-- Create a profile automatically when someone signs up.
-- The sign-up form passes full_name, phone and role in options.data.
-- Admin can never be chosen at sign-up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  chosen public.user_role := 'client';
begin
  if new.raw_user_meta_data ->> 'role' in ('client', 'professional', 'store') then
    chosen := (new.raw_user_meta_data ->> 'role')::public.user_role;
  end if;

  insert into public.profiles (id, role, full_name, phone)
  values (new.id, chosen, coalesce(new.raw_user_meta_data ->> 'full_name', ''), new.raw_user_meta_data ->> 'phone');

  if chosen = 'professional' then
    insert into public.professional_profiles (id) values (new.id);
  end if;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Users may edit their own profile, but not their role, verification or suspension
create or replace function public.protect_profile_fields()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() and auth.uid() is not null then
    new.role := old.role;
    new.verification := old.verification;
    new.is_suspended := old.is_suspended;
  end if;
  return new;
end $$;

create trigger profiles_protect before update on public.profiles
  for each row execute function public.protect_profile_fields();

-- Keep rating averages up to date when reviews change
create or replace function public.refresh_ratings()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  r record;
begin
  r := coalesce(new, old);
  if r.professional_id is not null then
    update public.professional_profiles p set
      rating_avg   = coalesce((select round(avg(rating)::numeric, 2) from public.reviews where professional_id = p.id and not is_hidden), 0),
      rating_count = (select count(*) from public.reviews where professional_id = p.id and not is_hidden)
    where p.id = r.professional_id;
  end if;
  if r.store_id is not null then
    update public.stores s set
      rating_avg   = coalesce((select round(avg(rating)::numeric, 2) from public.reviews where store_id = s.id and not is_hidden), 0),
      rating_count = (select count(*) from public.reviews where store_id = s.id and not is_hidden)
    where s.id = r.store_id;
  end if;
  return null;
end $$;

create trigger reviews_refresh_ratings after insert or update or delete on public.reviews
  for each row execute function public.refresh_ratings();

-- updated_at on every table that has it
do $$
declare t text;
begin
  foreach t in array array['profiles','professional_profiles','stores','products','orders','jobs','job_applications','payments','reports'] loop
    execute format('create trigger %I_touch before update on public.%I for each row execute function public.touch_updated_at()', t, t);
  end loop;
end $$;

-- --------------------------------------------------------------------------
-- 10. INDEXES (for the searches the site runs most)
-- --------------------------------------------------------------------------
create index on public.jobs (status, created_at desc);
create index on public.jobs (category_id);
create index on public.jobs (client_id);
create index on public.job_applications (professional_id);
create index on public.products (store_id) where is_active;
create index on public.messages (conversation_id, created_at);
create index on public.notifications (profile_id) where read_at is null;
create index on public.reviews (professional_id);
create index on public.reviews (store_id);
create index on public.portfolio_items (professional_id);
create index on public.orders (customer_id);
create index on public.orders (store_id);

-- --------------------------------------------------------------------------
-- 11. ROW LEVEL SECURITY
-- --------------------------------------------------------------------------
alter table public.profiles               enable row level security;
alter table public.categories             enable row level security;
alter table public.professional_profiles  enable row level security;
alter table public.professional_categories enable row level security;
alter table public.portfolio_items        enable row level security;
alter table public.saved_professionals    enable row level security;
alter table public.stores                 enable row level security;
alter table public.products               enable row level security;
alter table public.orders                 enable row level security;
alter table public.order_items            enable row level security;
alter table public.jobs                   enable row level security;
alter table public.job_applications       enable row level security;
alter table public.conversations          enable row level security;
alter table public.conversation_members   enable row level security;
alter table public.messages               enable row level security;
alter table public.agreements             enable row level security;
alter table public.milestones             enable row level security;
alter table public.payments               enable row level security;
alter table public.reviews                enable row level security;
alter table public.notifications          enable row level security;
alter table public.verification_requests  enable row level security;
alter table public.reports                enable row level security;
alter table public.audit_log              enable row level security;

-- Profiles: public marketplace info is readable; you edit only your own
create policy "profiles readable"      on public.profiles for select using (true);
create policy "profiles self update"   on public.profiles for update using (id = auth.uid() or public.is_admin());

-- Categories: anyone reads, admins manage
create policy "categories readable"    on public.categories for select using (true);
create policy "categories admin"       on public.categories for all using (public.is_admin()) with check (public.is_admin());

-- Professional profiles, their trades and portfolio: public read, owner writes
create policy "pros readable"          on public.professional_profiles for select using (true);
create policy "pros self update"       on public.professional_profiles for update using (id = auth.uid() or public.is_admin());
create policy "pro cats readable"      on public.professional_categories for select using (true);
create policy "pro cats owner"         on public.professional_categories for all using (professional_id = auth.uid()) with check (professional_id = auth.uid());
create policy "portfolio readable"     on public.portfolio_items for select using (true);
create policy "portfolio owner"        on public.portfolio_items for all using (professional_id = auth.uid()) with check (professional_id = auth.uid());

create policy "saved own"              on public.saved_professionals for all using (client_id = auth.uid()) with check (client_id = auth.uid());

-- Stores and products: public read, store owner writes
create policy "stores readable"        on public.stores for select using (true);
create policy "stores owner insert"    on public.stores for insert with check (owner_id = auth.uid() and exists (select 1 from public.profiles where id = auth.uid() and role = 'store'));
create policy "stores owner update"    on public.stores for update using (owner_id = auth.uid() or public.is_admin());
create policy "stores owner delete"    on public.stores for delete using (owner_id = auth.uid() or public.is_admin());
create policy "products readable"      on public.products for select using (is_active or exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()) or public.is_admin());
create policy "products owner write"   on public.products for all
  using (exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()))
  with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()));

-- Orders: the customer and the store can see them
create policy "orders parties read"    on public.orders for select using (customer_id = auth.uid() or exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()) or public.is_admin());
create policy "orders customer create" on public.orders for insert with check (customer_id = auth.uid());
create policy "orders store update"    on public.orders for update using (exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid()) or public.is_admin());
create policy "order items read"       on public.order_items for select using (exists (select 1 from public.orders o where o.id = order_id and (o.customer_id = auth.uid() or exists (select 1 from public.stores s where s.id = o.store_id and s.owner_id = auth.uid()))) or public.is_admin());
create policy "order items create"     on public.order_items for insert with check (exists (select 1 from public.orders o where o.id = order_id and o.customer_id = auth.uid() and o.status = 'pending'));

-- Jobs: open jobs are public; clients manage their own
create policy "jobs readable"          on public.jobs for select using (status <> 'draft' or client_id = auth.uid() or public.is_admin());
create policy "jobs client insert"     on public.jobs for insert with check (client_id = auth.uid());
create policy "jobs client update"     on public.jobs for update using (client_id = auth.uid() or public.is_admin());
create policy "jobs client delete"     on public.jobs for delete using (client_id = auth.uid());

-- Applications: seen by the professional who applied and the job's client
create policy "apps parties read"      on public.job_applications for select using (professional_id = auth.uid() or exists (select 1 from public.jobs j where j.id = job_id and j.client_id = auth.uid()) or public.is_admin());
create policy "apps pro insert"        on public.job_applications for insert with check (professional_id = auth.uid() and exists (select 1 from public.jobs j where j.id = job_id and j.status = 'open'));
create policy "apps parties update"    on public.job_applications for update using (professional_id = auth.uid() or exists (select 1 from public.jobs j where j.id = job_id and j.client_id = auth.uid()));

-- Messaging: only members of a conversation
create policy "conv members read"      on public.conversations for select using (public.is_conversation_member(id) or public.is_admin());
create policy "conv create"            on public.conversations for insert with check (auth.uid() is not null);
create policy "members read"           on public.conversation_members for select using (public.is_conversation_member(conversation_id) or public.is_admin());
create policy "members add"            on public.conversation_members for insert with check (profile_id = auth.uid() or public.is_conversation_member(conversation_id));
create policy "members update own"     on public.conversation_members for update using (profile_id = auth.uid());
create policy "messages read"          on public.messages for select using (public.is_conversation_member(conversation_id) or public.is_admin());
create policy "messages send"          on public.messages for insert with check (sender_id = auth.uid() and public.is_conversation_member(conversation_id));

-- Agreements and milestones: the two parties only; accepted versions are locked
create policy "agreements parties read"  on public.agreements for select using (client_id = auth.uid() or professional_id = auth.uid() or public.is_admin());
create policy "agreements parties create" on public.agreements for insert with check (client_id = auth.uid() or professional_id = auth.uid());
create policy "agreements parties update" on public.agreements for update using ((client_id = auth.uid() or professional_id = auth.uid()) and status in ('draft', 'sent'));
create policy "milestones parties read"  on public.milestones for select using (exists (select 1 from public.agreements a where a.id = agreement_id and (a.client_id = auth.uid() or a.professional_id = auth.uid())) or public.is_admin());
create policy "milestones parties write" on public.milestones for insert with check (exists (select 1 from public.agreements a where a.id = agreement_id and (a.client_id = auth.uid() or a.professional_id = auth.uid()) and a.status in ('draft', 'sent')));

-- Payments: readable by payer and payee. Status changes come from the
-- payment provider's webhook (Edge Function using the service role), never the browser.
create policy "payments parties read"  on public.payments for select using (payer_id = auth.uid() or payee_id = auth.uid() or public.is_admin());

-- Reviews: public read (unless hidden); only the client of a COMPLETED job can review it
create policy "reviews readable"       on public.reviews for select using (not is_hidden or reviewer_id = auth.uid() or public.is_admin());
create policy "reviews by client"      on public.reviews for insert with check (
  reviewer_id = auth.uid() and (
    exists (select 1 from public.jobs j where j.id = job_id and j.client_id = auth.uid() and j.status = 'completed' and j.hired_professional_id = reviews.professional_id)
    or exists (select 1 from public.orders o where o.id = order_id and o.customer_id = auth.uid() and o.status in ('collected', 'delivered') and o.store_id = reviews.store_id)
  ));
create policy "reviews moderate"       on public.reviews for update using (public.is_admin());

-- Notifications: your own only
create policy "notifications own read"   on public.notifications for select using (profile_id = auth.uid());
create policy "notifications own update" on public.notifications for update using (profile_id = auth.uid());

-- Verification: submit your own; admins review
create policy "verify own read"        on public.verification_requests for select using (profile_id = auth.uid() or public.is_admin());
create policy "verify own submit"      on public.verification_requests for insert with check (profile_id = auth.uid() and status = 'pending');
create policy "verify admin review"    on public.verification_requests for update using (public.is_admin());

-- Reports and disputes: reporter and admins
create policy "reports own read"       on public.reports for select using (reporter_id = auth.uid() or public.is_admin());
create policy "reports submit"         on public.reports for insert with check (reporter_id = auth.uid() and status = 'open');
create policy "reports admin update"   on public.reports for update using (public.is_admin());

-- Audit log: admins read; written by admins (or server code)
create policy "audit admin read"       on public.audit_log for select using (public.is_admin());
create policy "audit admin write"      on public.audit_log for insert with check (public.is_admin() and actor_id = auth.uid());

-- --------------------------------------------------------------------------
-- 12. STARTER DATA
-- --------------------------------------------------------------------------
insert into public.categories (slug, name, sort_order) values
  ('builders',      'Builders',        1),
  ('electricians',  'Electricians',    2),
  ('plumbers',      'Plumbers',        3),
  ('painters',      'Painters',        4),
  ('architects',    'Architects',      5),
  ('carpenters',    'Carpenters',      6),
  ('roofing',       'Roofing',         7),
  ('tiling',        'Tiling',          8),
  ('landscaping',   'Landscaping',     9),
  ('general-maintenance', 'General Maintenance', 10);

-- To make yourself an admin after you sign up, run (with your email):
--   update public.profiles set role = 'admin'
--   where id = (select id from auth.users where email = 'you@example.com');
