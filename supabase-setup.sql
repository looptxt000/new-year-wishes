-- Run this once in Supabase Dashboard > SQL Editor for project esxgzabpkjvfkxljduxz.
-- It creates the permanent shared-wish database and public voice/photo asset bucket.

create extension if not exists pgcrypto;

create table if not exists public.wish_links (
  id uuid primary key,
  data jsonb not null,
  created_at timestamptz not null default now()
);

alter table public.wish_links enable row level security;

grant usage on schema public to anon, authenticated;
grant insert on public.wish_links to anon, authenticated;

drop policy if exists "Anyone can save a shared wish" on public.wish_links;
create policy "Anyone can save a shared wish"
on public.wish_links for insert
to anon, authenticated
with check (jsonb_typeof(data) = 'object');

create or replace function public.get_wish(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select data
  from public.wish_links
  where id = p_id
  limit 1;
$$;

revoke all on function public.get_wish(uuid) from public;
grant execute on function public.get_wish(uuid) to anon, authenticated;

insert into storage.buckets (id, name, public)
values ('wish-assets', 'wish-assets', true)
on conflict (id) do update set public = true;

drop policy if exists "Allow shared wish asset uploads" on storage.objects;
create policy "Allow shared wish asset uploads"
on storage.objects for insert
to anon, authenticated
with check (bucket_id = 'wish-assets');

