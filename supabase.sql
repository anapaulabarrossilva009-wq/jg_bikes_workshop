-- Execute este script no SQL Editor do projeto Supabase.
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text default '',
  price numeric(10,2),
  stock integer not null default 0 check (stock >= 0),
  image_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.products enable row level security;
alter table public.admin_users enable row level security;

-- Visitantes podem consultar catálogo; somente usuários listados como admin alteram produtos.
drop policy if exists "public can read products" on public.products;
create policy "public can read products" on public.products for select using (true);

drop policy if exists "admins can insert products" on public.products;
create policy "admins can insert products" on public.products for insert to authenticated
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

drop policy if exists "admins can update products" on public.products;
create policy "admins can update products" on public.products for update to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()))
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

drop policy if exists "admins can delete products" on public.products;
create policy "admins can delete products" on public.products for delete to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

-- Tabela de administradores: cada usuário só pode consultar o próprio registro.
drop policy if exists "admins can read own admin row" on public.admin_users;
create policy "admins can read own admin row" on public.admin_users for select to authenticated
using (user_id = auth.uid());

-- Crie um bucket público para fotos dos produtos.
insert into storage.buckets (id, name, public)
values ('product-photos', 'product-photos', true)
on conflict (id) do nothing;

drop policy if exists "public can view product photos" on storage.objects;
create policy "public can view product photos" on storage.objects for select
using (bucket_id = 'product-photos');

drop policy if exists "admins can upload product photos" on storage.objects;
create policy "admins can upload product photos" on storage.objects for insert to authenticated
with check (
  bucket_id = 'product-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);

drop policy if exists "admins can update own product photos" on storage.objects;
create policy "admins can update own product photos" on storage.objects for update to authenticated
using (
  bucket_id = 'product-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
)
with check (
  bucket_id = 'product-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);

drop policy if exists "admins can delete own product photos" on storage.objects;
create policy "admins can delete own product photos" on storage.objects for delete to authenticated
using (
  bucket_id = 'product-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);

-- Depois de criar o usuário em Authentication > Users, autorize-o assim:
-- insert into public.admin_users (user_id) values ('UUID_DO_USUARIO_CRIADO');
