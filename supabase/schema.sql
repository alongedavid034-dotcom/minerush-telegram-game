-- MineRush backend schema
-- Run this once in Supabase SQL Editor.

create table if not exists public.players (
  telegram_id bigint primary key,
  username text,
  first_name text,
  points bigint not null default 0 check (points >= 0),
  total_taps bigint not null default 0 check (total_taps >= 0),
  energy integer not null default 100 check (energy between 0 and 100),
  last_energy_at timestamptz not null default now(),
  last_tap_at timestamptz,
  flagged boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tap_events (
  id bigint generated always as identity primary key,
  telegram_id bigint not null references public.players(telegram_id) on delete cascade,
  accepted boolean not null,
  reason text,
  created_at timestamptz not null default now()
);

create index if not exists tap_events_player_time_idx
  on public.tap_events (telegram_id, created_at desc);

alter table public.players enable row level security;
alter table public.tap_events enable row level security;

-- No direct browser writes. The Edge Function uses the service role.
drop policy if exists players_no_direct_access on public.players;
create policy players_no_direct_access on public.players
  for all to anon, authenticated using (false) with check (false);

drop policy if exists tap_events_no_direct_access on public.tap_events;
create policy tap_events_no_direct_access on public.tap_events
  for all to anon, authenticated using (false) with check (false);

create or replace function public.record_tap(
  p_telegram_id bigint,
  p_username text default null,
  p_first_name text default null
)
returns table (
  accepted boolean,
  reason text,
  points bigint,
  total_taps bigint,
  energy integer,
  flagged boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_player players%rowtype;
  v_now timestamptz := now();
  v_regen integer;
  v_energy integer;
begin
  -- Serialize taps for one Telegram account to prevent double-spend races.
  perform pg_advisory_xact_lock(p_telegram_id);

  insert into players (telegram_id, username, first_name)
  values (p_telegram_id, p_username, p_first_name)
  on conflict (telegram_id) do update set
    username = coalesce(excluded.username, players.username),
    first_name = coalesce(excluded.first_name, players.first_name),
    updated_at = v_now;

  select * into v_player from players where telegram_id = p_telegram_id for update;

  v_regen := greatest(0, floor(extract(epoch from (v_now - v_player.last_energy_at)) / 3)::integer);
  v_energy := least(100, v_player.energy + v_regen);

  if v_player.flagged then
    insert into tap_events (telegram_id, accepted, reason) values (p_telegram_id, false, 'flagged');
    return query select false, 'flagged'::text, v_player.points, v_player.total_taps, v_energy, true;
    return;
  end if;

  if v_player.last_tap_at is not null and v_now - v_player.last_tap_at < interval '500 milliseconds' then
    update players set energy = v_energy, last_energy_at = v_now, updated_at = v_now where telegram_id = p_telegram_id;
    insert into tap_events (telegram_id, accepted, reason) values (p_telegram_id, false, 'rate_limited');
    return query select false, 'rate_limited'::text, v_player.points, v_player.total_taps, v_energy, false;
    return;
  end if;

  if v_energy < 1 then
    update players set energy = v_energy, last_energy_at = v_now, updated_at = v_now where telegram_id = p_telegram_id;
    insert into tap_events (telegram_id, accepted, reason) values (p_telegram_id, false, 'out_of_energy');
    return query select false, 'out_of_energy'::text, v_player.points, v_player.total_taps, v_energy, false;
    return;
  end if;

  update players set
    points = points + 1,
    total_taps = total_taps + 1,
    energy = v_energy - 1,
    last_energy_at = v_now,
    last_tap_at = v_now,
    updated_at = v_now
  where telegram_id = p_telegram_id
  returning players.points, players.total_taps, players.energy, players.flagged
  into v_player.points, v_player.total_taps, v_player.energy, v_player.flagged;

  insert into tap_events (telegram_id, accepted, reason) values (p_telegram_id, true, 'accepted');
  return query select true, 'accepted'::text, v_player.points, v_player.total_taps, v_player.energy, v_player.flagged;
end;
$$;

revoke all on function public.record_tap(bigint, text, text) from public, anon, authenticated;
grant execute on function public.record_tap(bigint, text, text) to service_role;
