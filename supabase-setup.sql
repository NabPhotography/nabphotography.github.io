-- NAB Photography: database and security policies
-- در Supabase > SQL Editor اجرا کنید.

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text default '',
  price_label text default 'برای قیمت پیام دهید',
  image_url text default '',
  whatsapp_message text default '',
  sort_order integer not null default 100,
  created_at timestamptz not null default now()
);

create table if not exists public.media (
  id uuid primary key default gen_random_uuid(),
  title text default '',
  description text default '',
  media_url text not null,
  storage_path text not null,
  media_type text not null check (media_type in ('image','video')) ,
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.media enable row level security;

drop policy if exists "Public can view products" on public.products;
create policy "Public can view products" on public.products for select to anon, authenticated using (true);
drop policy if exists "Signed-in admin can manage products" on public.products;
create policy "Signed-in admin can manage products" on public.products for all to authenticated using (true) with check (true);

drop policy if exists "Public can view media metadata" on public.media;
create policy "Public can view media metadata" on public.media for select to anon, authenticated using (true);
drop policy if exists "Signed-in admin can manage media metadata" on public.media;
create policy "Signed-in admin can manage media metadata" on public.media for all to authenticated using (true) with check (true);

-- ساخت باکت عمومی برای فایل‌های نمایشی سایت؛ آپلود/حذف فقط برای کاربر واردشده
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('nab-media', 'nab-media', true, 52428800, array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime'])
on conflict (id) do update set public = true, file_size_limit = 52428800, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Authenticated users upload NAB media" on storage.objects;
create policy "Authenticated users upload NAB media" on storage.objects for insert to authenticated with check (bucket_id = 'nab-media');
drop policy if exists "Authenticated users delete NAB media" on storage.objects;
create policy "Authenticated users delete NAB media" on storage.objects for delete to authenticated using (bucket_id = 'nab-media');
drop policy if exists "Authenticated users update NAB media" on storage.objects;
create policy "Authenticated users update NAB media" on storage.objects for update to authenticated using (bucket_id = 'nab-media') with check (bucket_id = 'nab-media');

-- فایل‌های باکت عمومی از طریق URL قابل مشاهده‌اند؛ فهرست و مدیریت فایل‌ها از پنل انجام می‌شود.
