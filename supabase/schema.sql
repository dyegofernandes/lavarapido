-- LavaRápido — schema Supabase (Postgres)
-- Execute no SQL Editor do projeto Supabase.

create extension if not exists "pgcrypto";

-- Perfis
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null check (role in ('admin', 'cliente')),
  nome text not null default '',
  telefone text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.clientes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles (id) on delete set null,
  nome text not null,
  telefone text not null,
  email text,
  placa text not null,
  modelo text not null,
  observacoes text,
  created_at timestamptz not null default now()
);

create table if not exists public.servicos (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  descricao text,
  duracao_minutos int not null default 60,
  preco numeric(10,2) not null default 0,
  ativo boolean not null default true
);

create table if not exists public.empresa_config (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  logo_url text,
  whatsapp text,
  endereco text,
  mensagem_boas_vindas text,
  hora_abertura time not null default '08:00',
  hora_fechamento time not null default '18:00',
  slot_minutos int not null default 60,
  updated_at timestamptz not null default now()
);

create table if not exists public.agendamentos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null references public.clientes (id) on delete cascade,
  servico_id uuid not null references public.servicos (id),
  inicio timestamptz not null,
  fim timestamptz not null,
  status text not null default 'agendado'
    check (status in ('agendado', 'em_andamento', 'pronto', 'entregue', 'cancelado')),
  criado_por uuid references public.profiles (id),
  observacoes text,
  pagamento_status text
    check (pagamento_status is null or pagamento_status in ('pago', 'a_prazo', 'pendente')),
  pago_em date,
  pagar_em date,
  created_at timestamptz not null default now()
);

create table if not exists public.bloqueios_agenda (
  id uuid primary key default gen_random_uuid(),
  inicio timestamptz not null,
  fim timestamptz not null,
  motivo text
);

create table if not exists public.fotos_agendamento (
  id uuid primary key default gen_random_uuid(),
  agendamento_id uuid not null references public.agendamentos (id) on delete cascade,
  tipo text not null check (tipo in ('antes', 'depois', 'outro')),
  url text not null,
  created_at timestamptz not null default now()
);

-- Horários liberados por DATA específica do calendário
create table if not exists public.disponibilidade (
  id uuid primary key default gen_random_uuid(),
  data date not null,
  dia_semana int check (dia_semana between 0 and 6), -- legado / auxiliar
  hora time not null,
  ativo boolean not null default true,
  unique (data, hora)
);

-- Trigger: cria profile ao registrar usuário
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text := coalesce(new.raw_user_meta_data->>'role', 'cliente');
  v_nome text := coalesce(new.raw_user_meta_data->>'nome', '');
  v_telefone text := coalesce(new.raw_user_meta_data->>'telefone', '');
  v_placa text := upper(replace(coalesce(new.raw_user_meta_data->>'placa', 'SEMPLACA'), ' ', ''));
  v_modelo text := coalesce(nullif(new.raw_user_meta_data->>'modelo', ''), 'Não informado');
begin
  insert into public.profiles (id, role, nome, telefone)
  values (new.id, v_role, v_nome, v_telefone)
  on conflict (id) do update
    set nome = excluded.nome,
        telefone = excluded.telefone;

  if v_role = 'cliente' and not exists (
    select 1 from public.clientes c where c.user_id = new.id
  ) then
    insert into public.clientes (user_id, nome, telefone, email, placa, modelo)
    values (
      new.id,
      coalesce(nullif(v_nome, ''), split_part(coalesce(new.email, 'cliente'), '@', 1)),
      v_telefone,
      new.email,
      v_placa,
      v_modelo
    );
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Helpers RLS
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

alter table public.profiles enable row level security;
alter table public.clientes enable row level security;
alter table public.servicos enable row level security;
alter table public.empresa_config enable row level security;
alter table public.agendamentos enable row level security;
alter table public.bloqueios_agenda enable row level security;
alter table public.fotos_agendamento enable row level security;
alter table public.disponibilidade enable row level security;

-- profiles
create policy "profiles_select_own_or_admin" on public.profiles
  for select using (auth.uid() = id or public.is_admin());
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id);

-- empresa_config
create policy "empresa_select_auth" on public.empresa_config
  for select to authenticated using (true);
create policy "empresa_write_admin" on public.empresa_config
  for all using (public.is_admin()) with check (public.is_admin());

-- servicos
create policy "servicos_select_auth" on public.servicos
  for select to authenticated using (true);
create policy "servicos_write_admin" on public.servicos
  for all using (public.is_admin()) with check (public.is_admin());

-- clientes
create policy "clientes_admin_all" on public.clientes
  for all using (public.is_admin()) with check (public.is_admin());
create policy "clientes_select_own" on public.clientes
  for select using (user_id = auth.uid());
create policy "clientes_insert_own" on public.clientes
  for insert with check (user_id = auth.uid());
create policy "clientes_update_own" on public.clientes
  for update using (user_id = auth.uid());

-- agendamentos
create policy "agendamentos_admin_all" on public.agendamentos
  for all using (public.is_admin()) with check (public.is_admin());
create policy "agendamentos_select_own" on public.agendamentos
  for select using (
    exists (
      select 1 from public.clientes c
      where c.id = cliente_id and c.user_id = auth.uid()
    )
  );
create policy "agendamentos_insert_own" on public.agendamentos
  for insert with check (
    exists (
      select 1 from public.clientes c
      where c.id = cliente_id and c.user_id = auth.uid()
    )
  );

-- bloqueios
create policy "bloqueios_select_auth" on public.bloqueios_agenda
  for select to authenticated using (true);
create policy "bloqueios_write_admin" on public.bloqueios_agenda
  for all using (public.is_admin()) with check (public.is_admin());

-- fotos
create policy "fotos_admin_all" on public.fotos_agendamento
  for all using (public.is_admin()) with check (public.is_admin());
create policy "fotos_select_own" on public.fotos_agendamento
  for select using (
    exists (
      select 1
      from public.agendamentos a
      join public.clientes c on c.id = a.cliente_id
      where a.id = agendamento_id and c.user_id = auth.uid()
    )
  );

-- disponibilidade
create policy "disponibilidade_select_auth" on public.disponibilidade
  for select to authenticated using (true);
create policy "disponibilidade_write_admin" on public.disponibilidade
  for all using (public.is_admin()) with check (public.is_admin());

create table if not exists public.notificacoes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  titulo text not null,
  corpo text not null,
  tipo text not null default 'geral'
    check (tipo in ('status', 'promocao', 'lembrete', 'geral')),
  agendamento_id uuid references public.agendamentos (id) on delete set null,
  lida boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists notificacoes_user_id_idx on public.notificacoes (user_id, created_at desc);

alter table public.notificacoes enable row level security;

create policy "notificacoes_select_own" on public.notificacoes
  for select using (auth.uid() = user_id or public.is_admin());
create policy "notificacoes_update_own" on public.notificacoes
  for update using (auth.uid() = user_id);
create policy "notificacoes_insert_admin" on public.notificacoes
  for insert with check (public.is_admin() or auth.uid() = user_id);
create policy "notificacoes_delete_own_or_admin" on public.notificacoes
  for delete using (auth.uid() = user_id or public.is_admin());

-- Seeds
insert into public.empresa_config (nome, whatsapp, mensagem_boas_vindas, hora_abertura, hora_fechamento, slot_minutos)
select 'LavaRápido', '5511999999999', 'Bem-vindo ao seu lava-rápido!', '08:00', '18:00', 60
where not exists (select 1 from public.empresa_config);

insert into public.servicos (nome, descricao, duracao_minutos, preco)
select * from (values
  ('Lavagem simples', 'Externa com shampoo neutro', 30, 40.00),
  ('Lavagem completa', 'Externa + aspiração interna', 60, 70.00),
  ('Higienização interna', 'Bancos e painéis', 90, 120.00),
  ('Polimento', 'Remoção de riscos leves', 120, 220.00)
) as v(nome, descricao, duracao_minutos, preco)
where not exists (select 1 from public.servicos);

-- Disponibilidade: sem seed — admin libera dias no calendário do app.

-- Storage buckets (rode também no painel Storage se preferir)
insert into storage.buckets (id, name, public)
values ('logos', 'logos', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('fotos-carros', 'fotos-carros', true)
on conflict (id) do nothing;

create policy "logos_public_read" on storage.objects
  for select using (bucket_id = 'logos');
create policy "logos_admin_write" on storage.objects
  for all using (bucket_id = 'logos' and public.is_admin())
  with check (bucket_id = 'logos' and public.is_admin());

create policy "fotos_public_read" on storage.objects
  for select using (bucket_id = 'fotos-carros');
create policy "fotos_admin_write" on storage.objects
  for all using (bucket_id = 'fotos-carros' and public.is_admin())
  with check (bucket_id = 'fotos-carros' and public.is_admin());

-- Realtime (status do carro + notificações)
alter publication supabase_realtime add table public.agendamentos;
alter publication supabase_realtime add table public.notificacoes;

-- Após criar o usuário admin no Auth (e-mail/senha),
-- atualize o papel:
-- update public.profiles set role = 'admin', nome = 'Admin' where id = '<USER_UUID>';
