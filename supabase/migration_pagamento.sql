-- Pagamento ao entregar: pago agora ou a prazo
-- Rode no SQL Editor do Supabase.

alter table public.agendamentos
  add column if not exists pagamento_status text
    check (pagamento_status is null or pagamento_status in ('pago', 'a_prazo', 'pendente'));

alter table public.agendamentos
  add column if not exists pago_em date;

alter table public.agendamentos
  add column if not exists pagar_em date;

comment on column public.agendamentos.pagamento_status is 'pago | a_prazo | pendente';
comment on column public.agendamentos.pago_em is 'Data em que o valor entrou na conta';
comment on column public.agendamentos.pagar_em is 'Data combinada para pagamento (fiado)';
