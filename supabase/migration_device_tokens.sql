-- Tokens FCM para push no celular (popup do sistema)
-- Rode no SQL Editor do Supabase.

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null,
  plataforma text not null default 'android',
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

create index if not exists device_tokens_user_id_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

drop policy if exists "device_tokens_select_own" on public.device_tokens;
create policy "device_tokens_select_own" on public.device_tokens
  for select using (auth.uid() = user_id or public.is_admin());

drop policy if exists "device_tokens_upsert_own" on public.device_tokens;
create policy "device_tokens_upsert_own" on public.device_tokens
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Admin/service precisam ler tokens na Edge Function (service_role bypassa RLS)
