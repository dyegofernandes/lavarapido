# LavaRápido

App multiplataforma (Android e iPhone) para controle de lava-jato: agenda, clientes, serviços/preços, fotos do carro, WhatsApp, configuração de nome/logo da empresa e área do cliente.

## Stack

- **Flutter** (Android + iOS)
- **Supabase** (Auth, Postgres, Storage, Realtime)
- **WhatsApp** via link `wa.me` (MVP). Evolução futura: WhatsApp Business API.

## Modo demo (sem Supabase)

Sem configurar chaves, o app sobe com dados locais.

```bash
# Se o Flutter não estiver no PATH:
# $env:Path = "$env:USERPROFILE\flutter\bin;$env:Path"

cd app
flutter pub get
flutter run
```

Contas demo:

| Perfil  | E-mail            | Senha  |
|---------|-------------------|--------|
| Admin   | `admin@demo.com`  | `123456` |
| Cliente | `cliente@demo.com`| `123456` |

## Conectar ao Supabase (nuvem)

1. Crie um projeto em [supabase.com](https://supabase.com).
2. No SQL Editor, execute [`supabase/schema.sql`](supabase/schema.sql).
3. Em Authentication, crie um usuário admin e rode:

```sql
update public.profiles
set role = 'admin', nome = 'Admin'
where id = '<USER_UUID>';
```

4. Rode o app com as chaves:

```bash
cd app
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
```

## Funcionalidades

- Login admin / cliente
- Cadastro de clientes e veículos
- CRUD de serviços e preços
- Agenda do dia, bloqueio de horário, 1 vaga por slot
- Status: agendado → em andamento → pronto → entregue
- Fotos do carro (Storage)
- Botões WhatsApp (iniciou / pronto / livre)
- Configuração: **nome da empresa** + **logo** + WhatsApp + horários
- Cliente: agendar e acompanhar status do carro

## Estrutura

```
app/                 # Projeto Flutter
  lib/
    core/            # tema, widgets, whatsapp
    data/            # AppStore (demo + Supabase)
    features/        # telas
    models/
supabase/
  schema.sql         # tabelas, RLS, seeds, storage
PROMPT-LAVARAPIDO.md # especificação original
```

## Observações

- No Windows, ative o **Developer Mode** se o Flutter pedir suporte a symlinks.
- Adicione o Flutter ao PATH: `%USERPROFILE%\flutter\bin`
- WhatsApp Business API não faz parte deste MVP (apenas links `wa.me`).
