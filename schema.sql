-- Grow Together 2027 schema. Run in Supabase > SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.meetings (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 meeting_date date not null,
 location text,
 created_at timestamptz not null default now()
);
create table if not exists public.outreach_contacts (
 id uuid primary key default gen_random_uuid(),
 full_name text not null,
 whatsapp text not null,
 growth_areas text[] not null default '{}',
 personal_goal text,
 meeting_id uuid references public.meetings(id) on delete set null,
 stage text not null default 'New Contact'
   check (stage in ('New Contact','Meeting 1','Meeting 2','Meeting 3','Meeting 4')),
 follow_up_owner text,
 consent_at timestamptz not null,
 created_at timestamptz not null default now()
);
create table if not exists public.admin_users (
 user_id uuid primary key references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.admin_users where user_id=auth.uid()); $$;
alter table public.meetings enable row level security;
alter table public.outreach_contacts enable row level security;
alter table public.admin_users enable row level security;
drop policy if exists "Public can view meetings" on public.meetings;
create policy "Public can view meetings" on public.meetings for select to anon,authenticated using(true);
drop policy if exists "Public can register with consent" on public.outreach_contacts;
create policy "Public can register with consent" on public.outreach_contacts for insert to anon,authenticated
with check(length(trim(full_name)) between 1 and 120 and length(trim(whatsapp)) between 5 and 30 and consent_at is not null);
drop policy if exists "Admins can view contacts" on public.outreach_contacts;
create policy "Admins can view contacts" on public.outreach_contacts for select to authenticated using(public.is_admin());
drop policy if exists "Admins can update contacts" on public.outreach_contacts;
create policy "Admins can update contacts" on public.outreach_contacts for update to authenticated using(public.is_admin()) with check(public.is_admin());
drop policy if exists "Admins can delete contacts" on public.outreach_contacts;
create policy "Admins can delete contacts" on public.outreach_contacts for delete to authenticated using(public.is_admin());
drop policy if exists "Admins can manage meetings" on public.meetings;
create policy "Admins can manage meetings" on public.meetings for all to authenticated using(public.is_admin()) with check(public.is_admin());
drop policy if exists "Admins can view admin list" on public.admin_users;
create policy "Admins can view admin list" on public.admin_users for select to authenticated using(public.is_admin());
grant usage on schema public to anon,authenticated;
grant select on public.meetings to anon,authenticated;
grant insert on public.outreach_contacts to anon,authenticated;
grant select,update,delete on public.outreach_contacts to authenticated;
grant insert,update,delete on public.meetings to authenticated;
grant select on public.admin_users to authenticated;
grant execute on function public.is_admin() to authenticated;
-- Create the first admin under Supabase Authentication > Users.
-- Then replace the UUID below and run:
-- insert into public.admin_users(user_id) values ('YOUR-AUTH-USER-UUID');
