-- Run this in the Supabase SQL Editor for the project configured in resources.html.
-- Public visitors can read published resources and download files from the public bucket.
-- Only user IDs listed in admin_users can insert/delete resource rows or upload/delete bucket files.

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.resources (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('lesson', 'presentation', 'exam')),
  title text not null check (char_length(title) between 1 and 160),
  description text check (description is null or char_length(description) <= 2000),
  resource_url text check (resource_url is null or resource_url ~* '^https?://'),
  storage_path text,
  file_name text,
  is_published boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default now(),
  constraint resources_source_required check (resource_url is not null or storage_path is not null)
);

-- Upgrade the earlier link-based resources table safely.
alter table public.resources alter column resource_url drop not null;
alter table public.resources add column if not exists storage_path text;
alter table public.resources add column if not exists file_name text;

create index if not exists resources_published_created_at_idx
  on public.resources (is_published, created_at desc);

alter table public.admin_users enable row level security;
alter table public.resources enable row level security;

-- The function is used by RLS policies to check admin status without allowing users
-- to grant themselves admin privileges. The underlying table has no client write policy.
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
  with check ((select public.is_site_admin()) and created_by = (select auth.uid()));

drop policy if exists "Admins can update resources" on public.resources;
create policy "Admins can update resources"
  on public.resources for update to authenticated
  using ((select public.is_site_admin()))
  with check ((select public.is_site_admin()));

drop policy if exists "Admins can delete resources" on public.resources;
create policy "Admins can delete resources"
  on public.resources for delete to authenticated
  using ((select public.is_site_admin()));

-- A public bucket makes downloads available to visitors. Public buckets bypass read RLS,
-- but inserts/deletes still require the authenticated admin policies below.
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
  with check (bucket_id = 'club-resources' and (select public.is_site_admin()));

drop policy if exists "Admins can delete club resource files" on storage.objects;
create policy "Admins can delete club resource files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'club-resources' and (select public.is_site_admin()));

-- Admin provisioning:
-- 1. Create a user with email/password in Supabase Dashboard > Authentication > Users.
-- 2. Copy that user's UUID.
-- 3. Run this in the SQL Editor, replacing the UUID:
-- insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
