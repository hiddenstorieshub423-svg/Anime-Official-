-- Run this in Supabase SQL Editor.
create table if not exists public.ao_moderation (
  email_hash text primary key,
  status text not null default 'active'
    check (status in ('active', 'restricted', 'suspended', 'banned')),
  restriction_until timestamptz,
  reason text not null default '',
  updated_at timestamptz not null default now()
);

alter table public.ao_moderation enable row level security;
-- Browser users must not read or change moderation records directly.
revoke all on public.ao_moderation from anon, authenticated;
