-- Esquema opcional de Supabase para LA PREVIA (Auth + Mesas en Línea + Historial)
-- Pasa --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... al compilar o ejecutar.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null,
  email text,
  avatar_id text not null default 'dice',
  stats jsonb not null default '{"games":0,"tables":0,"bestScore":0}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.tables (
  id uuid primary key default gen_random_uuid(),
  code char(4) not null unique,
  name text not null,
  host_id text not null,
  mode text not null check (mode in ('local', 'online')),
  intensity text not null check (intensity in ('soft', 'normal', 'spicy')),
  track_drinks boolean not null default true,
  status text not null check (status in ('lobby', 'playing', 'closed')) default 'lobby',
  current_game text,
  active_turn_player_id text,
  players jsonb not null default '[]'::jsonb,
  game_state jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.match_history (
  id uuid primary key default gen_random_uuid(),
  table_id text not null,
  name text not null,
  date timestamptz not null default now(),
  winner_id text,
  scoreboard jsonb not null default '[]'::jsonb,
  user_id uuid references auth.users(id) on delete set null
);

alter table public.profiles enable row level security;
alter table public.tables enable row level security;
alter table public.match_history enable row level security;

-- Permisos explícitos para roles de PostgREST (anon / authenticated)
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.match_history to anon, authenticated;
grant select, insert, update on public.tables to anon, authenticated;
grant insert, update, delete on public.profiles, public.match_history to authenticated;

drop policy if exists "Profiles readable by everyone" on public.profiles;
drop policy if exists "Users manage own profile" on public.profiles;
create policy "Profiles readable by everyone" on public.profiles for select using (true);
create policy "Users manage own profile" on public.profiles for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Tables readable by everyone" on public.tables;
drop policy if exists "Authenticated users create/update tables" on public.tables;
drop policy if exists "Anyone can create or update online tables" on public.tables;
create policy "Tables readable by everyone" on public.tables for select using (true);
create policy "Anyone can create or update online tables" on public.tables for insert with check (true);
drop policy if exists "Anyone can update online tables" on public.tables;
create policy "Anyone can update online tables" on public.tables for update using (true) with check (true);

drop policy if exists "Match history readable" on public.match_history;
drop policy if exists "Authenticated users insert history" on public.match_history;
create policy "Match history readable" on public.match_history for select using (true);
create policy "Authenticated users insert history" on public.match_history for insert with check (auth.uid() is not null);

-- Trigger automático: crea el perfil en public.profiles al registrarse en auth.users
-- (Funciona incluso si la confirmación de correo está activa y session es null.)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nickname, email, avatar_id)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nickname', 'Jugador'),
    new.email,
    coalesce(new.raw_user_meta_data->>'avatar_id', 'dice')
  )
  on conflict (id) do update
  set nickname = excluded.nickname,
      email = excluded.email,
      avatar_id = excluded.avatar_id,
      updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'tables'
  ) then
    alter publication supabase_realtime add table public.tables;
  end if;
end $$;
