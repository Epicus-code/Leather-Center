-- =====================================================================
-- Лидер Центр — Supabase setup
-- Supabase → SQL Editor → New query → paste this whole file → Run.
-- Safe to run more than once.
-- =====================================================================

-- 1) Tables -------------------------------------------------------------
create table if not exists public.settings (
  id text primary key,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create table if not exists public.materials (
  id text primary key,
  data jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- private admin-only fields (cost, location, supplier)
create table if not exists public.costs (
  id text primary key,
  data jsonb not null default '{}'::jsonb
);
create table if not exists public.inquiries (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  material_id text,
  material_name text check (char_length(material_name) <= 200),
  qty numeric not null check (qty > 0 and qty < 1000000),
  name text not null check (char_length(name) between 1 and 80),
  contact text not null check (char_length(contact) between 1 and 120),
  msg text check (char_length(msg) <= 600),
  lang text check (lang in ('mn','en')),
  status text not null default 'New' check (status in ('New','Quoted','Fulfilled','Declined'))
);

-- 2) Row-level security --------------------------------------------------
-- Public sign-ups are turned off, so every signed-in user is a shop admin.
alter table public.settings  enable row level security;
alter table public.materials enable row level security;
alter table public.costs     enable row level security;
alter table public.inquiries enable row level security;

drop policy if exists "public read settings"  on public.settings;
drop policy if exists "admin write settings"  on public.settings;
drop policy if exists "public read materials" on public.materials;
drop policy if exists "admin write materials" on public.materials;
drop policy if exists "admin all costs"       on public.costs;
drop policy if exists "anyone sends request"  on public.inquiries;
drop policy if exists "admin reads requests"  on public.inquiries;
drop policy if exists "admin updates requests" on public.inquiries;
drop policy if exists "admin deletes requests" on public.inquiries;

create policy "public read settings"  on public.settings  for select to anon, authenticated using (true);
create policy "admin write settings"  on public.settings  for all    to authenticated using (true) with check (true);
create policy "public read materials" on public.materials for select to anon, authenticated using (true);
create policy "admin write materials" on public.materials for all    to authenticated using (true) with check (true);
create policy "admin all costs"       on public.costs     for all    to authenticated using (true) with check (true);
create policy "anyone sends request"  on public.inquiries for insert to anon, authenticated with check (status = 'New');
create policy "admin reads requests"  on public.inquiries for select to authenticated using (true);
create policy "admin updates requests" on public.inquiries for update to authenticated using (true) with check (true);
create policy "admin deletes requests" on public.inquiries for delete to authenticated using (true);

grant select on public.settings, public.materials to anon, authenticated;
grant insert on public.inquiries to anon, authenticated;
grant all on public.settings, public.materials, public.costs, public.inquiries to authenticated;

-- 3) Photo storage (public bucket, only signed-in users can upload/delete) --
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 20971520, array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do nothing;

drop policy if exists "admin upload photos" on storage.objects;
drop policy if exists "admin update photos" on storage.objects;
drop policy if exists "admin delete photos" on storage.objects;
create policy "admin upload photos" on storage.objects for insert to authenticated with check (bucket_id = 'photos');
create policy "admin update photos" on storage.objects for update to authenticated using (bucket_id = 'photos');
create policy "admin delete photos" on storage.objects for delete to authenticated using (bucket_id = 'photos');

-- 4) Starting data (only added if missing) --------------------------------
insert into public.settings (id, data) values ('shop', $j${"name": "Лидер Центр", "currency": "₮", "tagline": "Гутал, цүнх, түрийвчний арьсан материалын бөөний төв", "tagline_en": "Wholesale leather for shoes, bags and wallets", "contact": "9999-9657, 9999-9834", "address": "БЗД, Офицеруудын ордон, Икс Апартмент хотхон, 1 давхар, Улаанбаатар", "phone": "9999-9657, 9999-9834", "email": "leathercenter1015@gmail.com", "coord": "47.914917, 106.974627", "fb": "https://www.facebook.com/leathercenter1015", "promo": "Хямдралын тасаг шинээр нээгдлээ! Бүх хээтэй арьс", "promo_en": "Our new discount section is open! All patterned leather", "promoPrice": "дэц 180₮ – 200₮", "logo": "images/logo.png", "promoImg": "images/hall.jpg"}$j$::jsonb) on conflict (id) do nothing;

insert into public.materials (id, data) values ('s1', $j${"name": "Гөлөмний арьс, 2.6 мм зузаан", "name_en": "Heavy back leather (гөлөм), 2.6 mm", "sku": "GOL-26", "type": "Cowhide", "tannage": "Other", "grade": "A", "finish": "Ширхэгтэй, хоёр өнгийн хээтэй", "color": "Хар-улаан", "color_en": "Black-red", "hex": "#5a2a24", "thick": 2.6, "stock": 2000, "reorder": 500, "price": 950, "sale": false, "desc": "Зузаан, бат бөх гөлөмний арьс. Зузааныг нь хэмжүүрээр шалгасан — 2.6 мм. Гутал, бүс, оосор, цүнхний ёроолд тохиромжтой.", "desc_en": "Thick, durable back leather, thickness checked with a gauge — 2.6 mm. Good for shoes, belts, straps and bag bases.", "photos": ["images/golom.jpg", "images/golom_caliper.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 2000, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s2', $j${"name": "Матрын хээтэй арьс — хар хүрэн", "name_en": "Croc-embossed leather — dark brown", "sku": "HEE-MAT-01", "type": "Cowhide", "tannage": "Chrome", "grade": "A", "finish": "Матрын хээ товойлгосон", "color": "Хар хүрэн", "color_en": "Dark brown", "hex": "#4a3a2c", "thick": 1.2, "stock": 1500, "reorder": 300, "price": 200, "sale": true, "desc": "Хямдралын тасаг! Товгор матрын хээтэй, антик өнгөлгөөтэй арьс — цүнх, түрийвч, бүсэнд гоё.", "desc_en": "Discount section! Antique-finish leather with deep croc embossing — great for bags, wallets and belts.", "photos": ["images/croc1.jpg", "images/croc2.jpg", "images/croc4.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 1500, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s3', $j${"name": "Гялгар матрын хээтэй арьс — ногоон, хөх, хүрэл", "name_en": "Glossy croc-pattern leather — green, navy, bronze", "sku": "HEE-MAT-02", "type": "Cowhide", "tannage": "Chrome", "grade": "A", "finish": "Гялгар, матрын хээ", "color": "Ногоон / хөх / хүрэл", "color_en": "Green / navy / bronze", "hex": "#1f4f4a", "thick": 1.2, "stock": 900, "reorder": 200, "price": 200, "sale": true, "desc": "Хямдралын тасаг! Гялалзсан матрын хээтэй арьс, хэд хэдэн өнгөөр.", "desc_en": "Discount section! Shiny croc-pattern leather in several colours.", "photos": ["images/croc_teal.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 900, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s4', $j${"name": "Могойн хээтэй арьс", "name_en": "Snake-print leather", "sku": "HEE-MOG-01", "type": "Cowhide", "tannage": "Chrome", "grade": "A", "finish": "Могойн хээ", "color": "Саарал, хөх, хүрэн, ягаан", "color_en": "Grey, blue, brown, purple", "hex": "#7d7a78", "thick": 1, "stock": 1100, "reorder": 200, "price": 200, "sale": true, "desc": "Хямдралын тасаг! Могойн хээтэй арьс — олон өнгө, хээний сонголттой.", "desc_en": "Discount section! Snake-print leather in many colours and patterns.", "photos": ["images/snake.jpg", "images/snake2.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 1100, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s5', $j${"name": "Өнгөт гөлгөр арьс", "name_en": "Smooth coloured leather", "sku": "GOL-ONG-01", "type": "Cowhide", "tannage": "Chrome", "grade": "A", "finish": "Гөлгөр", "color": "Хөх, саарал, улаан, шар", "color_en": "Blue, grey, red, yellow", "hex": "#c62828", "thick": 1.2, "stock": 1300, "reorder": 300, "price": 200, "sale": true, "desc": "Хямдралын тасаг! Тод өнгийн гөлгөр арьс — гутал, цүнх, жижиг эдлэлд.", "desc_en": "Discount section! Bright smooth leather for shoes, bags and small goods.", "photos": ["images/colors.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 1300, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s6', $j${"name": "Өнгөт ороомог арьс", "name_en": "Coloured leather in rolls", "sku": "ORO-01", "type": "Cowhide", "tannage": "Chrome", "grade": "B", "finish": "Матт", "color": "Хар хөх, улаан, хүрэн, шаргал", "color_en": "Navy, red, brown, tan", "hex": "#8a5a3a", "thick": 1.4, "stock": 2500, "reorder": 500, "price": 200, "sale": true, "desc": "Ороомгоор нь сонгож авах өнгөт арьс. Дэц 180₮-аас.", "desc_en": "Coloured leather to pick by the roll. From 180₮ per dm².", "photos": ["images/rolls.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 2500, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s7', $j${"name": "Арьсны хэсэг, үлдэгдэл — холимог өнгө", "name_en": "Leather pieces and offcuts — mixed colours", "sku": "HES-01", "type": "Other", "tannage": "Other", "grade": "B", "finish": "Холимог", "color": "Олон өнгө", "color_en": "Mixed", "hex": "#c9a04a", "thick": 1.2, "stock": 3000, "reorder": 500, "price": 180, "sale": true, "desc": "Жижиг эдлэл, засвар, гар урлалд тохирох арьсны хэсгүүд — маш олон өнгө.", "desc_en": "Leather pieces for small goods, repairs and crafts — lots of colours.", "photos": ["images/scraps.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 3000, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;
insert into public.materials (id, data) values ('s8', $j${"name": "Хямдралын тасаг — бүх арьс", "name_en": "Discount section — all leather", "sku": "HYAM-01", "type": "Other", "tannage": "Other", "grade": "B", "finish": "Холимог", "color": "Олон өнгө", "color_en": "Mixed", "hex": "#a0522d", "thick": 1.2, "stock": 5000, "reorder": 1000, "price": 180, "sale": true, "desc": "Хямдралын тасгийн бүх арьс дэц 180₮–200₮. Зурагт ороогүй маш их загвар байгаа — дэлгүүрт ирж үзээрэй!", "desc_en": "Everything in the discount section is 180–200₮ per dm². Many more designs in store — come and see!", "photos": ["images/hall.jpg"], "visible": true, "sample": true, "updatedAt": 1795930000000, "log": [{"t": 1795930000000, "delta": 5000, "note": "Эхний үлдэгдэл (жишээ)"}]}$j$::jsonb) on conflict (id) do nothing;

insert into public.costs (id, data) values ('s1', $j${"cost": null, "location": "", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s2', $j${"cost": null, "location": "Хямдралын тасаг", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s3', $j${"cost": null, "location": "Хямдралын тасаг", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s4', $j${"cost": null, "location": "Хямдралын тасаг", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s5', $j${"cost": null, "location": "Хямдралын тасаг", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s6', $j${"cost": null, "location": "", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s7', $j${"cost": null, "location": "", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;
insert into public.costs (id, data) values ('s8', $j${"cost": null, "location": "Хямдралын тасаг", "supplier": ""}$j$::jsonb) on conflict (id) do nothing;

-- Done. Open your website, click «Админ нэвтрэх» at the bottom and sign in.
