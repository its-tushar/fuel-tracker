create table if not exists public.fuel_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date timestamptz not null,
  odometer integer not null,
  liters double precision not null,
  cost double precision not null,
  is_full boolean not null default true,
  tag text,
  sort_index integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint fuel_logs_odometer_check check (odometer >= 0),
  constraint fuel_logs_liters_check check (liters > 0),
  constraint fuel_logs_cost_check check (cost >= 0),
  constraint fuel_logs_date_check check (date <= now() + interval '1 day')
);

create table if not exists public.service_records (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date timestamptz not null,
  odometer integer not null,
  cost double precision not null,
  sort_index integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint service_records_odometer_check check (odometer >= 0),
  constraint service_records_cost_check check (cost >= 0),
  constraint service_records_date_check check (date <= now() + interval '1 day')
);

-- NOTE: these CHECK constraints only apply to rows written AFTER this
-- migration is run. If any existing rows already violate them (e.g. from
-- a bad import), running this against a live database will fail with a
-- constraint-violation error -- clean up bad rows first, or add the
-- constraints as NOT VALID and VALIDATE separately if downtime must be
-- avoided. This file is not applied automatically; run it against your
-- Supabase project (SQL editor or `supabase db push`) yourself.

create index if not exists fuel_logs_user_date_idx
  on public.fuel_logs (user_id, date desc);

create index if not exists service_records_user_date_idx
  on public.service_records (user_id, date desc);

alter table public.fuel_logs enable row level security;
alter table public.service_records enable row level security;

drop policy if exists "Users can read their fuel logs" on public.fuel_logs;
create policy "Users can read their fuel logs"
  on public.fuel_logs
  for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert their fuel logs" on public.fuel_logs;
create policy "Users can insert their fuel logs"
  on public.fuel_logs
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update their fuel logs" on public.fuel_logs;
create policy "Users can update their fuel logs"
  on public.fuel_logs
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete their fuel logs" on public.fuel_logs;
create policy "Users can delete their fuel logs"
  on public.fuel_logs
  for delete
  using (auth.uid() = user_id);

drop policy if exists "Users can read their service records" on public.service_records;
create policy "Users can read their service records"
  on public.service_records
  for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert their service records" on public.service_records;
create policy "Users can insert their service records"
  on public.service_records
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update their service records" on public.service_records;
create policy "Users can update their service records"
  on public.service_records
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete their service records" on public.service_records;
create policy "Users can delete their service records"
  on public.service_records
  for delete
  using (auth.uid() = user_id);
