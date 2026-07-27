-- Corrige "Criar conta": cliente criado pelo trigger (security definer),
-- sem depender de sessão/RLS no app após signUp.
-- Rode no SQL Editor do Supabase.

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

drop policy if exists "clientes_insert_own" on public.clientes;
create policy "clientes_insert_own" on public.clientes
  for insert
  with check (auth.uid() is not null and user_id = auth.uid());
