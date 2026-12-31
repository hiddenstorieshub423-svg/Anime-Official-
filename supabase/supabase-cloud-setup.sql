-- Anime Official cloud-account foundation for Supabase.
-- Run this in Supabase SQL Editor before setting Netlify environment variables.
-- This creates shared identities and starter social tables. The current front-end
-- still stores feed/media/social activity locally until those screens are migrated.

create extension if not exists pgcrypto;

create table if not exists public.ao_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null check (username ~ '^[a-z0-9_]{3,24}$'),
  email text not null,
  display_name text not null default '',
  phone text not null default '',
  age text not null default '',
  interests text[] not null default '{}',
  avatar_url text,
  bio text not null default '',
  is_private boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists ao_profiles_username_lower_uq on public.ao_profiles (lower(username));
create index if not exists ao_profiles_created_at_idx on public.ao_profiles (created_at desc);

create or replace function public.ao_create_profile_for_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  wanted_username text;
begin
  wanted_username := lower(coalesce(new.raw_user_meta_data->>'username', ''));
  if wanted_username !~ '^[a-z0-9_]{3,24}$' then
    raise exception 'Username must be 3-24 characters: letters, numbers or underscore';
  end if;
  insert into public.ao_profiles (id, username, email, display_name, phone, age, interests)
  values (
    new.id,
    wanted_username,
    lower(new.email),
    left(coalesce(new.raw_user_meta_data->>'display_name', ''), 40),
    left(coalesce(new.raw_user_meta_data->>'phone', ''), 40),
    left(coalesce(new.raw_user_meta_data->>'age', ''), 8),
    coalesce(array(select jsonb_array_elements_text(coalesce(new.raw_user_meta_data->'interests', '[]'::jsonb))), '{}')
  );
  return new;
end;
$$;

drop trigger if exists ao_auth_user_profile on auth.users;
create trigger ao_auth_user_profile after insert on auth.users
for each row execute procedure public.ao_create_profile_for_user();

alter table public.ao_profiles enable row level security;
revoke all on public.ao_profiles from anon, authenticated;
grant select on public.ao_profiles to authenticated;
grant update (username, display_name, phone, age, interests, avatar_url, bio, is_private) on public.ao_profiles to authenticated;
drop policy if exists ao_profiles_read_own on public.ao_profiles;
drop policy if exists ao_profiles_update_own on public.ao_profiles;
create policy ao_profiles_read_own on public.ao_profiles for select to authenticated using (auth.uid() = id);
create policy ao_profiles_update_own on public.ao_profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- Starter shared social schema for the next migration stage.
create table if not exists public.ao_posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.ao_profiles(id) on delete cascade,
  caption text not null default '',
  media_path text,
  media_type text,
  visibility text not null default 'public' check (visibility in ('public','followers','private')),
  created_at timestamptz not null default now()
);
create index if not exists ao_posts_created_idx on public.ao_posts (created_at desc, id desc);
create index if not exists ao_posts_user_idx on public.ao_posts (user_id, created_at desc);

create table if not exists public.ao_follows (
  follower_id uuid not null references public.ao_profiles(id) on delete cascade,
  followed_id uuid not null references public.ao_profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, followed_id),
  check (follower_id <> followed_id)
);
create index if not exists ao_follows_followed_idx on public.ao_follows (followed_id, created_at desc);

create table if not exists public.ao_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.ao_posts(id) on delete cascade,
  user_id uuid not null references public.ao_profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists ao_comments_post_idx on public.ao_comments (post_id, created_at asc);

create table if not exists public.ao_reactions (
  user_id uuid not null references public.ao_profiles(id) on delete cascade,
  post_id uuid not null references public.ao_posts(id) on delete cascade,
  reaction text not null check (reaction in ('like','favorite')),
  created_at timestamptz not null default now(),
  primary key (user_id, post_id, reaction)
);
create index if not exists ao_reactions_post_idx on public.ao_reactions (post_id, reaction);

alter table public.ao_posts enable row level security;
alter table public.ao_follows enable row level security;
alter table public.ao_comments enable row level security;
alter table public.ao_reactions enable row level security;
revoke all on public.ao_posts, public.ao_follows, public.ao_comments, public.ao_reactions from anon, authenticated;
-- Policies are intentionally not opened yet: publish/read rules and moderation checks
-- must be designed before social tables are exposed to clients.
