-- ============================================================
-- Dao Chronicle — Missing Tables Fix
-- Run this in Supabase SQL Editor
-- ============================================================

-- ── Shop Ingredients ────────────────────────────────────────
create table if not exists public.shop_ingredients (
  id          uuid default gen_random_uuid() primary key,
  name        text unique not null,
  category    text default 'Herb',
  rarity      text default 'Common',
  description text,
  effect_hint text,
  price       int  default 100,
  in_stock    boolean default true,
  created_at  timestamptz default now()
);

-- ── Alchemy Recipes ──────────────────────────────────────────
create table if not exists public.alchemy_recipes (
  id            uuid default gen_random_uuid() primary key,
  pill_name     text unique not null,
  rarity        text default 'Common',
  effect        text,
  min_qi_level  text default 'Mortal',
  success_rate  int  default 80,
  ingredients   jsonb default '[]',  -- [{name, qty}]
  pill_points   int  default 1,
  pill_track    text default 'qi',
  stat_boost    jsonb default '{}',
  recipe_color  text default 'var(--gold-dim)',
  created_at    timestamptz default now()
);

-- ── RLS for new tables ───────────────────────────────────────
alter table public.shop_ingredients enable row level security;
alter table public.alchemy_recipes  enable row level security;

create policy "shop_ingr_read"  on public.shop_ingredients for select using (auth.role() = 'authenticated');
create policy "shop_ingr_admin" on public.shop_ingredients for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));
create policy "alch_rec_read"   on public.alchemy_recipes  for select using (auth.role() = 'authenticated');
create policy "alch_rec_admin"  on public.alchemy_recipes  for all    using (exists(select 1 from public.profiles where id = auth.uid() and is_admin = true));

-- ── Seed: Shop Ingredients ───────────────────────────────────
insert into public.shop_ingredients (name, category, rarity, description, effect_hint, price) values
  ('Bodhi Leaf',          'Herb',    'Uncommon', 'Blätter des heiligen Bodhi-Baums.',              'Seelen-Klarheit +5',     300),
  ('Spirit Flame Crystal','Crystal', 'Rare',     'Kristall aus geronnener Geisterflamme.',         'Feuer-Qi +10',           1200),
  ('Frostlotus Petal',    'Flower',  'Uncommon', 'Eiskalte Blütenblätter des Geisterlotus.',       'Soul-Eis +5',            500),
  ('Dragon Blood Herb',   'Herb',    'Rare',     'Mit drakonischem Blut durchdrungenes Kraut.',    'Körper-Qi +15',          2000),
  ('Moon Dew Essence',    'Essence', 'Common',   'Tau gesammelt unter Vollmond auf Seelenstein.',  'Basis-Seelen +3',        400),
  ('Phoenix Feather Ash', 'Ash',     'Epic',     'Asche einer echten Phönixfeder.',               'Urfeuer +25',            8000),
  ('Thunder Root',        'Root',    'Common',   'Vom Blitz getroffene Pflanzenwurzel.',           'Donner-Qi +8',           600),
  ('Life Spring Water',   'Essence', 'Common',   'Wasser aus einer Qi-gesegneten Quelle.',         'Lebens-Seele +4',        350),
  ('Dreamlotus Extract',  'Flower',  'Rare',     'Extrakt des traumhaften Geisterlotus.',          'Seelen-Tiefe +12',       2200),
  ('Iron Blood Fungus',   'Herb',    'Common',   'Pilz mit eisenhartem Blut-Qi.',                  'Körper-Qi +6',           450),
  ('Earth Core Shard',    'Crystal', 'Uncommon', 'Splitter vom Erdkern.',                          'Erd-Qi +8',              700),
  ('Spirit Nebel Dew',    'Essence', 'Common',   'Nebel verdichtet zu Tautropfen.',                'Mind-Kultivierung +3',   400),
  ('Void Crystal',        'Crystal', 'Rare',     'Kristall aus dem Nichts zwischen den Welten.',   'Leere-Qi +10',           1800),
  ('Heaven Silk Thread',  'Material','Epic',     'Faden aus dem Gewebe des Himmels.',              'Himmels-Qi +20',         5000),
  ('Demon Core Fragment', 'Crystal', 'Rare',     'Splitter eines Dämonenherzkerns.',               'Dunkles Qi +12',         2500)
on conflict (name) do nothing;

-- ── Seed: Alchemy Recipes ────────────────────────────────────
insert into public.alchemy_recipes (pill_name, rarity, effect, min_qi_level, success_rate, ingredients, pill_points, pill_track, recipe_color) values
  ('Mind Cultivation Pill',    'Uncommon', 'Klärt das Bewusstsein und löst mentale Blockaden. Soul +50.',
   'Mortal', 90,
   '[{"name":"Bodhi Leaf","qty":2},{"name":"Moon Dew Essence","qty":1}]',
   2, 'soul', '#60a5fa'),

  ('Qi Boosting Pill',         'Uncommon', 'Stärkt den Qi-Fluss. Qi-Power +80.',
   'Beginner', 90,
   '[{"name":"Thunder Root","qty":1},{"name":"Iron Blood Fungus","qty":1},{"name":"Moon Dew Essence","qty":1}]',
   2, 'qi', '#06b6d4'),

  ('Body Refinement Pill',     'Uncommon', 'Stählt Körper und Meridiane. STR +2, END +2.',
   'Beginner', 85,
   '[{"name":"Dragon Blood Herb","qty":1},{"name":"Iron Blood Fungus","qty":2}]',
   3, 'qi', '#34d399'),

  ('Soul Clarity Pill',        'Rare', 'Löst Seelenschleier. Soul-Power +150. Soul-Stufe +0.25.',
   'Veteran', 70,
   '[{"name":"Bodhi Leaf","qty":2},{"name":"Dreamlotus Extract","qty":1},{"name":"Moon Dew Essence","qty":2}]',
   4, 'soul', '#a78bfa'),

  ('Crimson Flame Burst Pill', 'Rare', 'Verstärkt Feuer-Qi-Angriffe massiv. Qi-Power +200.',
   'Master', 60,
   '[{"name":"Spirit Flame Crystal","qty":2},{"name":"Dragon Blood Herb","qty":1}]',
   4, 'qi', '#f97316'),

  ('Glacial Soul Pill',        'Rare', 'Stärkt Eis-Seelen-Techniken. Soul-Power +180.',
   'Master', 60,
   '[{"name":"Frostlotus Petal","qty":2},{"name":"Dreamlotus Extract","qty":1}]',
   4, 'soul', '#67e8f9'),

  ('Bodhi Insight Core',       'Rare', 'Erhöht Einsicht und Fokus. INT +3, Soul-Stufe +0.5.',
   'Expert', 65,
   '[{"name":"Bodhi Leaf","qty":2},{"name":"Dreamlotus Extract","qty":1},{"name":"Spirit Nebel Dew","qty":1}]',
   5, 'soul', '#c084fc'),

  ('Phoenix Fire Essence Dan', 'Epic', 'Massiver Feuer-Qi-Boost. Qi-Power +400. Gefährlich.',
   'Sage', 35,
   '[{"name":"Phoenix Feather Ash","qty":1},{"name":"Spirit Flame Crystal","qty":1},{"name":"Dragon Blood Herb","qty":1}]',
   8, 'qi', '#f59e0b'),

  ('Void Transcendence Pill',  'Legendary', 'Öffnet die Leere im Inneren. Durchbruchs-Unterstützung.',
   'Lord', 25,
   '[{"name":"Void Crystal","qty":2},{"name":"Heaven Silk Thread","qty":1},{"name":"Phoenix Feather Ash","qty":1}]',
   12, 'both', '#8b5cf6')

on conflict (pill_name) do nothing;
