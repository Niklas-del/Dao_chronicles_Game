-- ============================================================
-- Dao Chronicle — Full Schema for Cultivation Tracker App
-- Run this in: Supabase Dashboard → SQL Editor → New Query
-- This replaces / extends the previous schema
-- ============================================================

-- ── Profiles ────────────────────────────────────────────────
-- Drop old profile trigger if exists, recreate cleanly
drop trigger if exists on_auth_user_created on auth.users;
drop function if exists public.handle_new_user();

create table if not exists public.profiles (
  id         uuid references auth.users(id) on delete cascade primary key,
  username   text,
  role       text default 'player',
  is_admin   boolean default false,
  created_at timestamptz default now()
);

create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, username, role, is_admin)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data->>'role', 'player'),
    false
  )
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ── Characters ───────────────────────────────────────────────
create table if not exists public.characters (
  id           uuid default gen_random_uuid() primary key,
  user_id      uuid references auth.users(id) on delete cascade not null,
  name         text not null default 'Cultivator',

  -- Cultivation
  qi_stage     text default 'Mortal',
  qi_sublevel  text default 'Early',
  qi_power     int  default 100,
  qi_pill_pts  int  default 0,
  soul_stage   text default 'Mortal',
  soul_sublevel text default 'Early',
  soul_power   int  default 100,
  soul_pill_pts int default 0,

  -- Core stats
  stat_str     int default 10,
  stat_agi     int default 10,
  stat_end     int default 10,
  stat_int     int default 10,

  -- JSONB blobs
  daos         jsonb default '{}',
  equipment    jsonb default '{}',
  map_data     jsonb default '{}',

  -- Currency
  gold         int  default 0,

  created_at   timestamptz default now(),
  updated_at   timestamptz default now()
);

-- ── Character Items ──────────────────────────────────────────
create table if not exists public.character_items (
  id           uuid default gen_random_uuid() primary key,
  character_id uuid references public.characters(id) on delete cascade not null,
  item_name    text not null,
  quantity     int  default 1,
  custom_data  jsonb default '{}',
  created_at   timestamptz default now()
);

-- ── Character Skills ─────────────────────────────────────────
create table if not exists public.character_skills (
  id           uuid default gen_random_uuid() primary key,
  character_id uuid references public.characters(id) on delete cascade not null,
  skill_name   text not null,
  skill_type   text default 'combat', -- 'combat' or 'cultivation'
  custom_data  jsonb default '{}',
  created_at   timestamptz default now()
);

-- ── Character Companions ─────────────────────────────────────
create table if not exists public.character_companions (
  id             uuid default gen_random_uuid() primary key,
  character_id   uuid references public.characters(id) on delete cascade not null,
  companion_name text not null,
  custom_data    jsonb default '{}',
  created_at     timestamptz default now()
);

-- ── Character Ingredients (Alchemy) ─────────────────────────
create table if not exists public.character_ingredients (
  id              uuid default gen_random_uuid() primary key,
  character_id    uuid references public.characters(id) on delete cascade not null,
  ingredient_name text not null,
  quantity        int  default 0,
  unique(character_id, ingredient_name)
);

-- ── Gold Transactions ────────────────────────────────────────
create table if not exists public.gold_transactions (
  id           uuid default gen_random_uuid() primary key,
  character_id uuid references public.characters(id) on delete cascade not null,
  amount       int  not null,
  reason       text,
  created_at   timestamptz default now()
);

-- ── Global Catalog Tables ────────────────────────────────────

create table if not exists public.items (
  id             uuid default gen_random_uuid() primary key,
  name           text unique not null,
  type           text,
  subtype        text,
  rank           text,
  energy         text,
  specialization text,
  effect         text,
  bonuses        jsonb default '{}',
  abilities      jsonb default '[]',
  pill_points    int  default 0,
  pill_track     text default 'qi',
  growth         jsonb,
  image_url      text,
  price          int  default 100,
  created_at     timestamptz default now()
);

create table if not exists public.skills (
  id             uuid default gen_random_uuid() primary key,
  name           text unique not null,
  type           text,
  rank           text,
  rarity         text,
  subcategory    text,
  focus          text,
  description_en text,
  description_de text,
  effect_en      text,
  effect_de      text,
  created_at     timestamptz default now()
);

create table if not exists public.companions (
  id             uuid default gen_random_uuid() primary key,
  name           text unique not null,
  rank           text,
  element        text[],
  category_en    text,
  category_de    text,
  description_en text,
  description_de text,
  abilities_en   text[],
  abilities_de   text[],
  evolution_en   text[],
  evolution_de   text[],
  created_at     timestamptz default now()
);

-- ── Plaques (Lore) ───────────────────────────────────────────
create table if not exists public.plaques (
  id          uuid default gen_random_uuid() primary key,
  name        text not null,
  category    text default 'Power',
  rank        text,
  description text,
  lore        text,
  tags        text[],
  image_url   text,
  sort_order  int  default 0,
  created_at  timestamptz default now()
);

-- ── Shop Items ───────────────────────────────────────────────
create table if not exists public.shop_items (
  id         uuid default gen_random_uuid() primary key,
  item_name  text not null,
  price      int  default 100,
  stock      int  default -1, -- -1 = unlimited
  is_active  boolean default true,
  created_at timestamptz default now()
);

-- ── Alchemy Recipes ──────────────────────────────────────────
create table if not exists public.recipes (
  id          uuid default gen_random_uuid() primary key,
  name        text unique not null,
  output_item text not null,
  rarity      text default 'Blue',
  success_rate int default 90,
  category    text default 'Alchemy',
  ingredients jsonb default '[]', -- [{name, qty}]
  effect      text,
  recipe_color text default 'var(--gold-dim)',
  created_at  timestamptz default now()
);

-- ── Campaigns (keep for multiplayer) ────────────────────────
create table if not exists public.campaigns (
  id          uuid default gen_random_uuid() primary key,
  name        text not null,
  description text,
  dm_id       uuid references auth.users(id) on delete cascade not null,
  invite_code text unique default substr(md5(random()::text), 1, 8),
  status      text default 'active',
  created_at  timestamptz default now(),
  updated_at  timestamptz default now()
);

create table if not exists public.campaign_members (
  id          uuid default gen_random_uuid() primary key,
  campaign_id uuid references public.campaigns(id) on delete cascade not null,
  user_id     uuid references auth.users(id) on delete cascade not null,
  role        text default 'player',
  joined_at   timestamptz default now(),
  unique(campaign_id, user_id)
);

-- ── Row Level Security ───────────────────────────────────────
alter table public.profiles            enable row level security;
alter table public.characters          enable row level security;
alter table public.character_items     enable row level security;
alter table public.character_skills    enable row level security;
alter table public.character_companions enable row level security;
alter table public.character_ingredients enable row level security;
alter table public.gold_transactions   enable row level security;
alter table public.items               enable row level security;
alter table public.skills              enable row level security;
alter table public.companions          enable row level security;
alter table public.plaques             enable row level security;
alter table public.shop_items          enable row level security;
alter table public.recipes             enable row level security;
alter table public.campaigns           enable row level security;
alter table public.campaign_members    enable row level security;

-- Drop all old policies first
do $$ declare r record;
begin
  for r in select schemaname, tablename, policyname from pg_policies where schemaname = 'public'
  loop execute format('drop policy if exists %I on %I.%I', r.policyname, r.schemaname, r.tablename);
  end loop;
end $$;

-- Profiles
create policy "profiles_own"   on public.profiles for all  using (auth.uid() = id);
create policy "profiles_read"  on public.profiles for select using (true);

-- Characters: own full access, admin sees all
create policy "chars_own"    on public.characters for all    using (user_id = auth.uid());
create policy "chars_admin"  on public.characters for select using (
  exists(select 1 from public.profiles where id = auth.uid() and is_admin = true)
);
create policy "chars_admin_w" on public.characters for all using (
  exists(select 1 from public.profiles where id = auth.uid() and is_admin = true)
);

-- Character sub-tables: owner + admin
create policy "citems_own"   on public.character_items        for all using (exists(select 1 from public.characters where id = character_items.character_id        and user_id = auth.uid()));
create policy "cskills_own"  on public.character_skills       for all using (exists(select 1 from public.characters where id = character_skills.character_id       and user_id = auth.uid()));
create policy "ccomps_own"   on public.character_companions   for all using (exists(select 1 from public.characters where id = character_companions.character_id   and user_id = auth.uid()));
create policy "cingr_own"    on public.character_ingredients  for all using (exists(select 1 from public.characters where id = character_ingredients.character_id  and user_id = auth.uid()));
create policy "cgold_own"    on public.gold_transactions      for all using (exists(select 1 from public.characters where id = gold_transactions.character_id      and user_id = auth.uid()));

-- Admin write access to sub-tables
create policy "citems_admin"  on public.character_items       for all using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "cskills_admin" on public.character_skills      for all using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "ccomps_admin"  on public.character_companions  for all using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "cingr_admin"   on public.character_ingredients for all using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));

-- Catalog: everyone authenticated can read, only admins can write
create policy "items_read"     on public.items      for select using (auth.role() = 'authenticated');
create policy "items_admin"    on public.items      for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "skills_read"    on public.skills     for select using (auth.role() = 'authenticated');
create policy "skills_admin"   on public.skills     for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "comps_read"     on public.companions for select using (auth.role() = 'authenticated');
create policy "comps_admin"    on public.companions for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "plaques_read"   on public.plaques    for select using (auth.role() = 'authenticated');
create policy "plaques_admin"  on public.plaques    for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "shop_read"      on public.shop_items for select using (auth.role() = 'authenticated');
create policy "shop_admin"     on public.shop_items for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "recipes_read"   on public.recipes    for select using (auth.role() = 'authenticated');
create policy "recipes_admin"  on public.recipes    for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));

-- Campaigns
create policy "camps_insert"  on public.campaigns for insert with check (dm_id = auth.uid());
create policy "camps_select"  on public.campaigns for select using (dm_id = auth.uid());
create policy "camps_update"  on public.campaigns for update using (dm_id = auth.uid());
create policy "camps_delete"  on public.campaigns for delete using (dm_id = auth.uid());
create policy "cm_select"     on public.campaign_members for select using (user_id = auth.uid());
create policy "cm_insert"     on public.campaign_members for insert with check (auth.uid() is not null);
create policy "cm_delete"     on public.campaign_members for delete using (user_id = auth.uid());

-- ── Storage bucket for images ────────────────────────────────
insert into storage.buckets (id, name, public)
values ('item-images', 'item-images', true)
on conflict (id) do nothing;

create policy "item_images_read"   on storage.objects for select using (bucket_id = 'item-images');
create policy "item_images_upload" on storage.objects for insert with check (bucket_id = 'item-images' and auth.role() = 'authenticated');
create policy "item_images_delete" on storage.objects for delete using (bucket_id = 'item-images' and auth.role() = 'authenticated');
