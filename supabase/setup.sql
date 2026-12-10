-- Run this in the Supabase SQL Editor for the project configured in resources.html.
-- Public visitors can read published resources. Only user IDs listed in admin_users can publish or delete.

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.resources (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('lesson', 'presentation', 'exam')),
  title text not null check (char_length(title) between 1 and 160),
  description text check (description is null or char_length(description) <= 2000),
  resource_url text not null check (resource_url ~* '^https?://'),
  is_published boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users (id),
  created_at timestamptz not null default now()
);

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

-- Admin provisioning:
-- 1. Create a user with email/password in Supabase Dashboard > Authentication > Users.
-- 2. Copy that user's UUID.
-- 3. Run this in the SQL Editor, replacing the UUID:
-- insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
