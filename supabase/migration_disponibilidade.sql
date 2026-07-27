-- Migração: horários disponíveis por dia da semana
-- Rode no SQL Editor do Supabase (projeto já existente).

create table if not exists public.disponibilidade (
  id uuid primary key default gen_random_uuid(),
  dia_semana int not null check (dia_semana between 0 and 6), -- 0=domingo ... 6=sábado
  hora time not null,
  ativo boolean not null default true,
  unique (dia_semana, hora)
);

alter table public.disponibilidade enable row level security;

drop policy if exists "disponibilidade_select_auth" on public.disponibilidade;
create policy "disponibilidade_select_auth" on public.disponibilidade
  for select to authenticated using (true);

drop policy if exists "disponibilidade_write_admin" on public.disponibilidade;
create policy "disponibilidade_write_admin" on public.disponibilidade
  for all using (public.is_admin()) with check (public.is_admin());

-- Seed: segunda a sábado, 08:00–17:00 de hora em hora
insert into public.disponibilidade (dia_semana, hora, ativo)
select d.dia, t.hora::time, true
from generate_series(1, 6) as d(dia)
cross join (
  values
    ('08:00'), ('09:00'), ('10:00'), ('11:00'),
    ('12:00'), ('13:00'), ('14:00'), ('15:00'),
    ('16:00'), ('17:00')
) as t(hora)
on conflict (dia_semana, hora) do nothing;
