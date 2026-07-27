-- Corrige permissão para admin criar clientes
-- Rode no SQL Editor do Supabase.

-- 1) Garante que o seu usuário é admin
update public.profiles p
set role = 'admin',
    nome = coalesce(nullif(p.nome, ''), 'Admin')
from auth.users u
where p.id = u.id
  and lower(u.email) = lower('dyego.fernandes.vieira@gmail.com');

-- Se o profile não existir (usuário criado antes do trigger), cria:
insert into public.profiles (id, role, nome, telefone)
select u.id, 'admin', coalesce(u.raw_user_meta_data->>'nome', 'Admin'), ''
from auth.users u
where lower(u.email) = lower('dyego.fernandes.vieira@gmail.com')
  and not exists (select 1 from public.profiles p where p.id = u.id);

-- 2) Recria is_admin com security definer (evita falha por RLS)
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin'
  );
$$;

-- 3) Garante políticas de clientes para admin
drop policy if exists "clientes_admin_all" on public.clientes;
create policy "clientes_admin_all" on public.clientes
  for all
  using (public.is_admin())
  with check (public.is_admin());

-- Admin também pode inserir cliente sem user_id (cadastro manual)
drop policy if exists "clientes_insert_admin" on public.clientes;
create policy "clientes_insert_admin" on public.clientes
  for insert
  with check (public.is_admin());

-- Conferência
select u.email, p.role, p.nome, public.is_admin() as sou_admin_agora
from auth.users u
join public.profiles p on p.id = u.id
where lower(u.email) = lower('dyego.fernandes.vieira@gmail.com');
