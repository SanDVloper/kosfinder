-- 001_init.sql
-- Skema awal KosFinder Versi 1: tabel profiles, tabel kos, indeks, dan kebijakan RLS.

create extension if not exists pgcrypto;

-- 1. Tabel profil pemilik kos (1-to-1 dengan auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) > 0),
  whatsapp text not null check (char_length(trim(whatsapp)) > 0),
  created_at timestamptz not null default now()
);

-- 2. Tabel data kos (many-to-1 ke auth.users)
create table if not exists public.kos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(trim(name)) > 0),
  area text not null check (char_length(trim(area)) > 0),
  address text not null check (char_length(trim(address)) > 0),
  price_per_month integer not null check (price_per_month > 0),
  gender_type text not null check (gender_type in ('Putra', 'Putri', 'Campur')),
  available_rooms integer not null default 0 check (available_rooms >= 0),
  facilities text[] not null default '{}',
  contact_whatsapp text not null check (char_length(trim(contact_whatsapp)) > 0),
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. Indeks untuk pencarian, filter, pengurutan, dan query milik pemilik
create index if not exists idx_kos_owner_id on public.kos (owner_id);
create index if not exists idx_kos_price_per_month on public.kos (price_per_month);
create index if not exists idx_kos_gender_type on public.kos (gender_type);
create index if not exists idx_kos_created_at on public.kos (created_at desc);
create index if not exists idx_kos_facilities on public.kos using gin (facilities);

-- 4. Row Level Security: public.profiles
alter table public.profiles enable row level security;

create policy "profiles_select_own"
  on public.profiles
  for select
  to authenticated
  using (auth.uid() = id);

create policy "profiles_insert_own"
  on public.profiles
  for insert
  to authenticated
  with check (auth.uid() = id);

-- 5. Row Level Security: public.kos
alter table public.kos enable row level security;

create policy "kos_select_public"
  on public.kos
  for select
  to anon, authenticated
  using (true);

create policy "kos_insert_own"
  on public.kos
  for insert
  to authenticated
  with check (auth.uid() = owner_id);

create policy "kos_update_own"
  on public.kos
  for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "kos_delete_own"
  on public.kos
  for delete
  to authenticated
  using (auth.uid() = owner_id);
