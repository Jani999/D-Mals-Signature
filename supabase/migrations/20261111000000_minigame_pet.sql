-- ═══════════════════════════════════════════════════════════════════════════
-- D'mals Signature — Minigame Pet + Reward Box
-- Jalankan di Supabase SQL Editor (atau `supabase db push`), lalu jalankan
-- 20261111000100_seed_pets.sql untuk mengisi katalog 20 pet.
--
-- Semua angka permainan ada di mg_config() (sumber kebenaran server).
-- lib/minigame/minigame_config.dart menyalin angka yang sama untuk tampilan.
-- Tidak ada data lama yang dihapus/diubah (gacha_tickets, gacha_history,
-- gacha_prizes tetap utuh).
-- ═══════════════════════════════════════════════════════════════════════════

-- ── KONFIGURASI ─────────────────────────────────────────────────────────────
create or replace function public.mg_config()
returns jsonb language sql immutable as $$
  select '{
    "box_min_order_k": 50,
    "boxes_per_order": 1,
    "paid_statuses": ["selesai", "dibayar"],
    "start_slots": 5,
    "cycle_seconds": 10800,
    "points": {
      "common": {"min": 1, "max": 100,  "skew": 1.0},
      "rare":   {"min": 1, "max": 500,  "skew": 0.6},
      "legend": {"min": 1, "max": 1000, "skew": 0.4}
    },
    "drop": {
      "box":   {"common": 70, "rare": 25, "legend": 5},
      "gacha": {"common": 70, "rare": 27, "legend": 3}
    },
    "gacha_cost_1x": 500,
    "gacha_cost_10x": 5000,
    "pity_legend": 50
  }'::jsonb
$$;

-- ── TABEL ───────────────────────────────────────────────────────────────────
create table if not exists public.pets (
  id     int primary key,
  slug   text not null unique,
  name   text not null,
  tier   text not null check (tier in ('common', 'rare', 'legend')),
  image  text not null
);

create table if not exists public.user_pets (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  pet_id           int  not null references public.pets (id),
  status           text not null default 'storage' check (status in ('active', 'storage')),
  slot_index       int,
  cycle_started_at timestamptz,
  obtained_from    text not null check (obtained_from in ('box', 'gacha')),
  created_at       timestamptz not null default now(),
  check ((status = 'active') = (slot_index is not null and cycle_started_at is not null))
);
create unique index if not exists user_pets_slot_uniq
  on public.user_pets (user_id, slot_index) where status = 'active';
create index if not exists user_pets_user_idx on public.user_pets (user_id);

create table if not exists public.pet_boxes (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  order_id    text not null,
  order_seq   int  not null default 1,
  tier        text not null check (tier in ('common', 'rare', 'legend')),
  status      text not null default 'unclaimed' check (status in ('unclaimed', 'claimed')),
  pet_id      int references public.pets (id),
  created_at  timestamptz not null default now(),
  claimed_at  timestamptz,
  unique (order_id, order_seq)
);
create index if not exists pet_boxes_user_idx on public.pet_boxes (user_id);

create table if not exists public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  type        text not null,
  title       text not null,
  body        text,
  payload     jsonb not null default '{}'::jsonb,
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index if not exists notifications_user_idx
  on public.notifications (user_id, created_at desc);

create table if not exists public.gacha_state (
  user_id            uuid primary key references auth.users (id) on delete cascade,
  pulls_since_legend int not null default 0
);

create table if not exists public.pet_gacha_requests (
  user_id         uuid not null references auth.users (id) on delete cascade,
  idempotency_key text not null,
  result          jsonb not null,
  created_at      timestamptz not null default now(),
  primary key (user_id, idempotency_key)
);

-- ── RLS: user hanya bisa MEMBACA miliknya; semua perubahan lewat RPC ───────
alter table public.pets               enable row level security;
alter table public.user_pets          enable row level security;
alter table public.pet_boxes          enable row level security;
alter table public.notifications      enable row level security;
alter table public.gacha_state        enable row level security;
alter table public.pet_gacha_requests enable row level security;

drop policy if exists pets_read on public.pets;
create policy pets_read on public.pets for select using (true);
drop policy if exists user_pets_read on public.user_pets;
create policy user_pets_read on public.user_pets for select using (user_id = auth.uid());
drop policy if exists pet_boxes_read on public.pet_boxes;
create policy pet_boxes_read on public.pet_boxes for select using (user_id = auth.uid());
drop policy if exists notifications_read on public.notifications;
create policy notifications_read on public.notifications for select using (user_id = auth.uid());
drop policy if exists gacha_state_read on public.gacha_state;
create policy gacha_state_read on public.gacha_state for select using (user_id = auth.uid());

-- ── HELPER (internal, tidak bisa dipanggil client) ─────────────────────────
create or replace function public.mg_roll_tier(p_source text)
returns text language plpgsql volatile as $$
declare
  w jsonb := mg_config() -> 'drop' -> p_source;
  total int := (w->>'common')::int + (w->>'rare')::int + (w->>'legend')::int;
  r int := floor(random() * total)::int;
begin
  if r < (w->>'legend')::int then return 'legend'; end if;
  if r < (w->>'legend')::int + (w->>'rare')::int then return 'rare'; end if;
  return 'common';
end $$;

-- poin = min + floor((max - min + 1) * u^skew), u ∈ [0,1)
create or replace function public.mg_roll_points(p_tier text)
returns int language plpgsql volatile as $$
declare
  c jsonb := mg_config() -> 'points' -> p_tier;
  mn int := (c->>'min')::int;
  mx int := (c->>'max')::int;
  v int;
begin
  v := mn + floor((mx - mn + 1) * power(random(), (c->>'skew')::numeric))::int;
  return least(greatest(v, mn), mx);
end $$;

create or replace function public.mg_random_pet(p_tier text)
returns int language sql volatile as $$
  select id from public.pets where tier = p_tier order by random() limit 1
$$;

-- Ubah saldo Poin & Reward (satu-satunya sumber saldo) + catat riwayat.
-- p_amount negatif = pengeluaran; ditolak jika saldo kurang.
create or replace function public.mg_apply_points(
  p_user uuid, p_amount int, p_type text, p_desc text)
returns int language plpgsql security definer set search_path = public as $$
declare bal int;
begin
  insert into points_wallet (user_id, balance, lifetime_earned, updated_at)
  values (p_user, 0, 0, now())
  on conflict (user_id) do nothing;

  select balance into bal from points_wallet where user_id = p_user for update;
  if bal + p_amount < 0 then
    raise exception 'POIN_KURANG' using errcode = 'P0001';
  end if;

  update points_wallet
     set balance = bal + p_amount,
         lifetime_earned = lifetime_earned + greatest(p_amount, 0),
         updated_at = now()
   where user_id = p_user;

  insert into points_history (user_id, type, amount, balance_after, description)
  values (p_user, p_type, p_amount, bal + p_amount, p_desc);
  return bal + p_amount;
end $$;

-- Slot kosong pertama, atau null kalau penuh.
create or replace function public.mg_free_slot(p_user uuid)
returns int language sql stable as $$
  select s from generate_series(0, (mg_config()->>'start_slots')::int - 1) s
  where not exists (select 1 from user_pets
                    where user_id = p_user and status = 'active' and slot_index = s)
  order by s limit 1
$$;

-- Tambah pet ke koleksi; otomatis dipasang kalau masih ada slot.
create or replace function public.mg_grant_pet(p_user uuid, p_pet int, p_from text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare slot int; up public.user_pets;
begin
  perform pg_advisory_xact_lock(hashtext('mg_slots:' || p_user::text));
  slot := mg_free_slot(p_user);
  insert into user_pets (user_id, pet_id, status, slot_index, cycle_started_at, obtained_from)
  values (p_user, p_pet,
          case when slot is null then 'storage' else 'active' end,
          slot,
          case when slot is null then null else now() end,
          p_from)
  returning * into up;
  return jsonb_build_object('user_pet_id', up.id, 'pet_id', up.pet_id,
                            'status', up.status,
                            'tier', (select tier from pets where id = p_pet));
end $$;

create or replace function public.mg_uid()
returns uuid language plpgsql stable as $$
begin
  if auth.uid() is null then
    raise exception 'BELUM_LOGIN' using errcode = 'P0001';
  end if;
  return auth.uid();
end $$;

-- ── HOOK PESANAN: pesanan dibayar/selesai & ≥ ambang → kotak harta ─────────
create or replace function public.mg_on_order_paid()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  cfg jsonb := mg_config();
  i int;
  t text;
  box_id uuid;
begin
  if not (cfg->'paid_statuses') ? new.status then return new; end if;
  if coalesce(new.total_price, 0) < (cfg->>'box_min_order_k')::int then return new; end if;
  if new.user_id is null then return new; end if;

  for i in 1 .. (cfg->>'boxes_per_order')::int loop
    t := mg_roll_tier('box');
    insert into pet_boxes (user_id, order_id, order_seq, tier)
    values (new.user_id::uuid, new.id::text, i, t)
    on conflict (order_id, order_seq) do nothing
    returning id into box_id;

    if box_id is not null then
      insert into notifications (user_id, type, title, body, payload)
      values (new.user_id::uuid, 'reward_box',
              'Kotak harta untukmu!',
              'Terima kasih sudah belanja di D''mals Signature. Buka kotaknya dan temukan pet barumu.',
              jsonb_build_object('box_id', box_id, 'tier', t, 'order_id', new.id::text));
    end if;
  end loop;
  return new;
end $$;

drop trigger if exists mg_order_reward_box on public.orders;
create trigger mg_order_reward_box
  after insert or update of status on public.orders
  for each row execute function public.mg_on_order_paid();

-- ── RPC: STATE ──────────────────────────────────────────────────────────────
create or replace function public.mg_state()
returns jsonb language plpgsql security definer set search_path = public as $$
declare uid uuid := mg_uid();
begin
  return jsonb_build_object(
    'server_now', now(),
    'balance', coalesce((select balance from points_wallet where user_id = uid), 0),
    'slots', (mg_config()->>'start_slots')::int,
    'cycle_seconds', (mg_config()->>'cycle_seconds')::int,
    'pulls_since_legend', coalesce((select pulls_since_legend from gacha_state where user_id = uid), 0),
    'pets', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', id, 'pet_id', pet_id, 'status', status, 'slot_index', slot_index,
        'cycle_started_at', cycle_started_at, 'obtained_from', obtained_from,
        'created_at', created_at) order by created_at)
      from user_pets where user_id = uid), '[]'::jsonb)
  );
end $$;

-- ── RPC: CLAIM KOTAK ────────────────────────────────────────────────────────
create or replace function public.mg_claim_box(p_box_id uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  uid uuid := mg_uid();
  b public.pet_boxes;
  pet int;
  granted jsonb;
begin
  select * into b from pet_boxes where id = p_box_id and user_id = uid for update;
  if not found then raise exception 'KOTAK_TIDAK_ADA' using errcode = 'P0001'; end if;
  if b.status = 'claimed' then raise exception 'KOTAK_SUDAH_DIBUKA' using errcode = 'P0001'; end if;

  pet := mg_random_pet(b.tier);
  granted := mg_grant_pet(uid, pet, 'box');
  update pet_boxes set status = 'claimed', pet_id = pet, claimed_at = now() where id = b.id;
  update notifications set read_at = coalesce(read_at, now())
   where user_id = uid and type = 'reward_box' and payload->>'box_id' = b.id::text;
  return granted;
end $$;

-- ── RPC: KLAIM POIN (satu pet, atau semua jika p_user_pet_id null) ─────────
create or replace function public.mg_claim_points(p_user_pet_id uuid default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  uid uuid := mg_uid();
  cyc interval := make_interval(secs => (mg_config()->>'cycle_seconds')::int);
  r record;
  pts int;
  total int := 0;
  items jsonb := '[]'::jsonb;
  bal int;
begin
  for r in
    select up.id, p.tier from user_pets up join pets p on p.id = up.pet_id
     where up.user_id = uid and up.status = 'active'
       and up.cycle_started_at + cyc <= now()
       and (p_user_pet_id is null or up.id = p_user_pet_id)
     for update of up
  loop
    pts := mg_roll_points(r.tier);
    total := total + pts;
    items := items || jsonb_build_object('user_pet_id', r.id, 'points', pts);
    update user_pets set cycle_started_at = now() where id = r.id;
  end loop;

  if total > 0 then
    bal := mg_apply_points(uid, total, 'pet_claim',
             'Hasil merawat pet (' || jsonb_array_length(items) || ' pet)');
  else
    bal := coalesce((select balance from points_wallet where user_id = uid), 0);
  end if;
  return jsonb_build_object('total', total, 'items', items, 'balance', bal);
end $$;

-- ── RPC: PASANG / SIMPAN ────────────────────────────────────────────────────
create or replace function public.mg_set_active(p_user_pet_id uuid, p_active boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  uid uuid := mg_uid();
  up public.user_pets;
  slot int;
  claimed jsonb := null;
begin
  perform pg_advisory_xact_lock(hashtext('mg_slots:' || uid::text));
  select * into up from user_pets where id = p_user_pet_id and user_id = uid for update;
  if not found then raise exception 'PET_TIDAK_ADA' using errcode = 'P0001'; end if;

  if p_active then
    if up.status = 'active' then return jsonb_build_object('ok', true); end if;
    slot := mg_free_slot(uid);
    if slot is null then raise exception 'SLOT_PENUH' using errcode = 'P0001'; end if;
    update user_pets set status = 'active', slot_index = slot, cycle_started_at = now()
     where id = up.id;
  else
    if up.status = 'storage' then return jsonb_build_object('ok', true); end if;
    -- Hasil yang sudah siap tidak hangus: diklaim dulu sebelum disimpan.
    claimed := mg_claim_points(up.id);
    update user_pets set status = 'storage', slot_index = null, cycle_started_at = null
     where id = up.id;
  end if;
  return jsonb_build_object('ok', true, 'claimed', claimed);
end $$;

-- ── RPC: PASANG TERBAIK ─────────────────────────────────────────────────────
create or replace function public.mg_equip_best()
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  uid uuid := mg_uid();
  r record;
  slot int;
  n int := 0;
begin
  perform pg_advisory_xact_lock(hashtext('mg_slots:' || uid::text));
  for r in
    select up.id from user_pets up join pets p on p.id = up.pet_id
     where up.user_id = uid and up.status = 'storage'
     order by case p.tier when 'legend' then 3 when 'rare' then 2 else 1 end desc,
              up.created_at
  loop
    slot := mg_free_slot(uid);
    exit when slot is null;
    update user_pets set status = 'active', slot_index = slot, cycle_started_at = now()
     where id = r.id;
    n := n + 1;
  end loop;
  return jsonb_build_object('equipped', n);
end $$;

-- ── RPC: GACHA (1x / 10x) ───────────────────────────────────────────────────
create or replace function public.mg_gacha(p_count int, p_key text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  uid uuid := mg_uid();
  cfg jsonb := mg_config();
  cost int;
  pity int := (cfg->>'pity_legend')::int;
  counter int;
  tiers text[] := '{}';
  t text;
  i int;
  results jsonb := '[]'::jsonb;
  bal int;
  res jsonb;
  prior jsonb;
begin
  if p_count not in (1, 10) then raise exception 'JUMLAH_TIDAK_VALID' using errcode = 'P0001'; end if;
  if coalesce(length(p_key), 0) < 8 then raise exception 'KEY_TIDAK_VALID' using errcode = 'P0001'; end if;

  -- Idempoten: permintaan dengan key sama mengembalikan hasil yang sama.
  perform pg_advisory_xact_lock(hashtext('mg_gacha:' || uid::text));
  select result into prior from pet_gacha_requests where user_id = uid and idempotency_key = p_key;
  if found then return prior; end if;

  cost := case p_count when 1 then (cfg->>'gacha_cost_1x')::int else (cfg->>'gacha_cost_10x')::int end;
  bal := mg_apply_points(uid, -cost,
           case p_count when 1 then 'gacha_1x' else 'gacha_10x' end,
           'Gacha pet ' || p_count || 'x');

  insert into gacha_state (user_id) values (uid) on conflict (user_id) do nothing;
  select pulls_since_legend into counter from gacha_state where user_id = uid for update;

  for i in 1 .. p_count loop
    counter := counter + 1;
    if counter >= pity then t := 'legend'; else t := mg_roll_tier('gacha'); end if;
    if t = 'legend' then counter := 0; end if;
    tiers := tiers || t;
  end loop;

  -- Jaminan 10x: minimal 1 Rare atau lebih.
  if p_count = 10 and not ('rare' = any (tiers) or 'legend' = any (tiers)) then
    tiers[10] := 'rare';
  end if;

  update gacha_state set pulls_since_legend = counter where user_id = uid;

  foreach t in array tiers loop
    results := results || mg_grant_pet(uid, mg_random_pet(t), 'gacha');
  end loop;

  res := jsonb_build_object('results', results, 'balance', bal,
                            'pulls_since_legend', counter);
  insert into pet_gacha_requests (user_id, idempotency_key, result) values (uid, p_key, res);
  return res;
end $$;

-- ── RPC: NOTIFIKASI DIBACA ──────────────────────────────────────────────────
create or replace function public.mg_mark_notifications_read(p_ids uuid[] default null)
returns void language sql security definer set search_path = public as $$
  update notifications set read_at = now()
   where user_id = mg_uid() and read_at is null
     and (p_ids is null or id = any (p_ids));
$$;

-- ── Hak akses fungsi ────────────────────────────────────────────────────────
revoke all on function public.mg_apply_points(uuid, int, text, text) from public, anon, authenticated;
revoke all on function public.mg_grant_pet(uuid, int, text) from public, anon, authenticated;
revoke all on function public.mg_on_order_paid() from public, anon, authenticated;
grant execute on function public.mg_state() to authenticated;
grant execute on function public.mg_claim_box(uuid) to authenticated;
grant execute on function public.mg_claim_points(uuid) to authenticated;
grant execute on function public.mg_set_active(uuid, boolean) to authenticated;
grant execute on function public.mg_equip_best() to authenticated;
grant execute on function public.mg_gacha(int, text) to authenticated;
grant execute on function public.mg_mark_notifications_read(uuid[]) to authenticated;

-- ── Realtime saldo & notifikasi (abaikan jika sudah terdaftar) ─────────────
do $$
begin
  begin alter publication supabase_realtime add table public.points_wallet;
  exception when others then null; end;
  begin alter publication supabase_realtime add table public.notifications;
  exception when others then null; end;
end $$;
