-- Awakening Club resource hub setup. Safe to rerun on a new project or the earlier
-- link-based resource schema created by the previous version of this setup.
-- Public visitors can read published rows and download files from the public bucket.
-- Authenticated users must also be explicitly listed in admin_users to upload/delete.

begin;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.resources (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('lesson', 'exam', 'presentation')),
  title text not null check (char_length(title) between 1 and 160),
  description text check (description is null or char_length(description) <= 2000),
  resource_url text,
  storage_path text,
  file_name text,
  is_published boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default now()
);

-- Upgrade the earlier resources table in place. Keep existing link rows working;
-- new uploads use storage_path and file_name.
alter table public.resources alter column resource_url drop not null;
alter table public.resources add column if not exists storage_path text;
alter table public.resources add column if not exists file_name text;

-- Add the source constraint only when absent, preserving existing legacy link records.
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.resources'::regclass
      and conname = 'resources_source_required'
  ) then
    alter table public.resources
      add constraint resources_source_required
      check (resource_url is not null or storage_path is not null) not valid;
    alter table public.resources validate constraint resources_source_required;
  end if;
end
$$;

create index if not exists resources_published_created_at_idx
  on public.resources (is_published, created_at desc);

alter table public.admin_users enable row level security;
alter table public.resources enable row level security;

-- SECURITY DEFINER lets policies check admin membership without exposing admin rows.
create or replace function public.is_site_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_users
    where user_id = (select auth.uid())
  );
$$;
revoke all on function public.is_site_admin() from public;
grant execute on function public.is_site_admin() to anon, authenticated;

revoke all on table public.admin_users from anon, authenticated;
revoke all on table public.resources from anon, authenticated;
grant select on table public.admin_users to authenticated;
grant select on table public.resources to anon, authenticated;
grant insert, update, delete on table public.resources to authenticated;

drop policy if exists "Users can read their own admin record" on public.admin_users;
create policy "Users can read their own admin record"
  on public.admin_users for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "Anyone can read published resources and admins can read all" on public.resources;
create policy "Anyone can read published resources and admins can read all"
  on public.resources for select to anon, authenticated
  using (is_published or (select public.is_site_admin()));

drop policy if exists "Admins can publish resources" on public.resources;
create policy "Admins can publish resources"
  on public.resources for insert to authenticated
  with check (
    (select public.is_site_admin())
    and created_by = (select auth.uid())
    and (storage_path is null or storage_path like (select auth.uid()::text) || '/%')
  );

drop policy if exists "Admins can update resources" on public.resources;
create policy "Admins can update resources"
  on public.resources for update to authenticated
  using ((select public.is_site_admin()))
  with check ((select public.is_site_admin()));

drop policy if exists "Admins can delete resources" on public.resources;
create policy "Admins can delete resources"
  on public.resources for delete to authenticated
  using ((select public.is_site_admin()));

-- Public bucket permits unauthenticated downloads. Supabase still enforces the
-- configured size and MIME allowlist on uploads; write access is controlled by RLS.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'club-resources',
  'club-resources',
  true,
  52428800,
  array[
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  ]
)
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Admins can upload club resource files" on storage.objects;
create policy "Admins can upload club resource files"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'club-resources'
    and (select public.is_site_admin())
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists "Admins can delete club resource files" on storage.objects;
create policy "Admins can delete club resource files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'club-resources' and (select public.is_site_admin()));

commit;

-- Events are publicly readable only while published and upcoming. Event admins
-- reuse the same admin_users table and is_site_admin() function as resources.
begin;

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 160),
  description text check (description is null or char_length(description) <= 5000),
  starts_at timestamptz not null,
  location text not null check (char_length(btrim(location)) between 1 and 200),
  category text check (category is null or char_length(category) <= 80),
  registration_url text not null check (registration_url ~* '^https?://'),
  poster_path text,
  is_published boolean not null default false,
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default now(),
  check (not is_published or poster_path is not null)
);

create index if not exists events_published_starts_at_idx
  on public.events (is_published, starts_at);

alter table public.events enable row level security;
revoke all on table public.events from anon, authenticated;
grant select on table public.events to anon, authenticated;
grant insert, update, delete on table public.events to authenticated;

drop policy if exists "Anyone can read published upcoming events and admins can read all" on public.events;
create policy "Anyone can read published upcoming events and admins can read all"
  on public.events for select to anon, authenticated
  using (
    (is_published and starts_at >= now())
    or (select public.is_site_admin())
  );

drop policy if exists "Admins can create events" on public.events;
create policy "Admins can create events"
  on public.events for insert to authenticated
  with check (
    (select public.is_site_admin())
    and created_by = (select auth.uid())
    and (
      poster_path is null
      or poster_path like (select auth.uid()::text) || '/%'
    )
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

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'club-event-posters',
  'club-event-posters',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Admins can upload event posters" on storage.objects;
create policy "Admins can upload event posters"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'club-event-posters'
    and (select public.is_site_admin())
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists "Admins can delete event posters" on storage.objects;
create policy "Admins can delete event posters"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'club-event-posters'
    and (select public.is_site_admin())
  );

commit;

-- Admin provisioning (run separately after creating the account in Authentication > Users):
-- insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
