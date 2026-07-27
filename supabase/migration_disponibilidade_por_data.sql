-- Disponibilidade por DATA (não por dia da semana).
-- Rode no SQL Editor do Supabase.
-- Remove o seed antigo que liberava toda segunda–sábado automaticamente.

alter table public.disponibilidade
  add column if not exists data date;

-- Apaga horários antigos (por dia da semana) — agenda fica fechada até o admin liberar.
delete from public.disponibilidade
where data is null;

alter table public.disponibilidade
  alter column dia_semana drop not null;

alter table public.disponibilidade
  drop constraint if exists disponibilidade_dia_semana_hora_key;

create unique index if not exists disponibilidade_data_hora_uidx
  on public.disponibilidade (data, hora);

alter table public.disponibilidade
  alter column data set not null;
