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
  updated_at timestamptz not null default now()
);

create table if not exists public.service_records (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date timestamptz not null,
  odometer integer not null,
  cost double precision not null,
  sort_index integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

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
