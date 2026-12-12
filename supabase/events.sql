-- Add multilingual events without changing existing resources or join requests.
-- Run after setup.sql, which creates admin_users and public.is_site_admin().

begin;

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title_en text not null check (char_length(title_en) between 1 and 160),
  title_fr text not null check (char_length(title_fr) between 1 and 160),
  title_ar text not null check (char_length(title_ar) between 1 and 160),
  description_en text not null check (char_length(description_en) between 1 and 2000),
  description_fr text not null check (char_length(description_fr) between 1 and 2000),
  description_ar text not null check (char_length(description_ar) between 1 and 2000),
  location_en text check (location_en is null or char_length(location_en) <= 240),
  location_fr text check (location_fr is null or char_length(location_fr) <= 240),
  location_ar text check (location_ar is null or char_length(location_ar) <= 240),
  starts_at timestamptz not null,
  ends_at timestamptz check (ends_at is null or ends_at >= starts_at),
  registration_url text check (
    registration_url is null or registration_url ~ '^https://[^[:space:]]+$'
  ),
  image_url text,
  is_published boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default now()
);

alter table public.events
  add column if not exists image_url text;

create index if not exists events_published_starts_at_idx
  on public.events (starts_at)
  where is_published;

alter table public.events enable row level security;
revoke all on table public.events from anon, authenticated;
grant select on table public.events to anon, authenticated;
grant insert, update, delete on table public.events to authenticated;

drop policy if exists "Anyone can read published events and admins can read all"
  on public.events;
create policy "Anyone can read published events and admins can read all"
  on public.events for select to anon, authenticated
  using (is_published or (select public.is_site_admin()));

drop policy if exists "Admins can create events" on public.events;
create policy "Admins can create events"
  on public.events for insert to authenticated
  with check (
    (select public.is_site_admin())
    and created_by = (select auth.uid())
  );

drop policy if exists "Admins can update events" on public.events;
create policy "Admins can update events"
  on public.events for update to authenticated
  using ((select public.is_site_admin()))
  with check ((select public.is_site_admin()));

drop policy if exists "Admins can delete events" on public.events;
create policy "Admins can delete events"
  on public.events for delete to authenticated
  using ((select public.is_site_admin()));

commit;
