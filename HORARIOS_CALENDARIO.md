# Liberar agenda por calendário

## O que mudou
- Admin escolhe **datas no calendário**, adiciona horários e toca em **Salvar**.
- Só depois disso o cliente consegue marcar nesses dias.
- Sem dias salvos = agenda fechada.

## SQL obrigatório (Supabase)
Rode no SQL Editor:

`supabase/migration_disponibilidade_por_data.sql`

Isso apaga o seed antigo (seg–sáb automático) e passa a usar a coluna `data`.
