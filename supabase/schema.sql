-- ─────────────────────────────────────────────────────────────────────────────
-- Sorted — Supabase schema
-- Run this in the Supabase SQL editor (Dashboard → SQL Editor → New query)
-- ─────────────────────────────────────────────────────────────────────────────


-- ── profiles ─────────────────────────────────────────────────────────────────
create table if not exists public.profiles (
  id          uuid        primary key references auth.users on delete cascade,
  username    text        not null default '',
  avatar_url  text,
  streak      int         not null default 0,
  created_at  timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Users can read and write only their own profile
create policy "profiles: own row"
  on public.profiles
  using      (auth.uid() = id)
  with check (auth.uid() = id);


-- ── tasks ─────────────────────────────────────────────────────────────────────
create table if not exists public.tasks (
  id          uuid        primary key default gen_random_uuid(),
  user_id     uuid        not null references auth.users on delete cascade,
  title       text        not null,
  category    text        not null default 'Personal',
  time_label  text        not null default '',
  date_label  text        not null default '',
  priority    text        not null default 'medium'
                          check (priority in ('high', 'medium', 'low')),
  progress    int         not null default 0
                          check (progress >= 0 and progress <= 100),
  done        boolean     not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

alter table public.tasks enable row level security;

create policy "tasks: select own" on public.tasks
  for select using (auth.uid() = user_id);

create policy "tasks: insert own" on public.tasks
  for insert with check (auth.uid() = user_id);

create policy "tasks: update own" on public.tasks
  for update using (auth.uid() = user_id);

create policy "tasks: delete own" on public.tasks
  for delete using (auth.uid() = user_id);

-- Keep updated_at current automatically
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger tasks_set_updated_at
  before update on public.tasks
  for each row execute procedure public.set_updated_at();


-- ── Auto-create profile on sign-up ───────────────────────────────────────────
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, username)
  values (
    new.id,
    coalesce(
      new.raw_user_meta_data->>'username',
      split_part(new.email, '@', 1)
    )
  );
  return new;
end;
$$;

-- Drop first in case you're re-running this script
drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
