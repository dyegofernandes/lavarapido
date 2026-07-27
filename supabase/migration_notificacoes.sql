-- Notificações / comunicados / status push (in-app + local)
-- Rode no SQL Editor do Supabase.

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

drop policy if exists "notificacoes_select_own" on public.notificacoes;
create policy "notificacoes_select_own" on public.notificacoes
  for select using (auth.uid() = user_id or public.is_admin());

drop policy if exists "notificacoes_update_own" on public.notificacoes;
create policy "notificacoes_update_own" on public.notificacoes
  for update using (auth.uid() = user_id);

drop policy if exists "notificacoes_insert_admin" on public.notificacoes;
create policy "notificacoes_insert_admin" on public.notificacoes
  for insert with check (public.is_admin() or auth.uid() = user_id);

drop policy if exists "notificacoes_delete_own_or_admin" on public.notificacoes;
create policy "notificacoes_delete_own_or_admin" on public.notificacoes
  for delete using (auth.uid() = user_id or public.is_admin());

-- Realtime para o app do cliente receber na hora
alter publication supabase_realtime add table public.notificacoes;
