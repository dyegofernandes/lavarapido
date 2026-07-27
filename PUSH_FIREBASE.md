# Push na tela do celular (com o app FECHADO)

Sim, dá — no Android isso só funciona com **Firebase Cloud Messaging (FCM)**.
Hoje o app já está preparado; falta ligar o Firebase real (o arquivo atual é placeholder).

## Checklist (faça nesta ordem)

### 1) SQL no Supabase
Rode no SQL Editor (se ainda não rodou):

- `supabase/migration_device_tokens.sql`
- `supabase/migration_notificacoes.sql`

### 2) Criar Firebase
1. Abra https://console.firebase.google.com
2. **Criar projeto** → nome `LavaRapido`
3. **Adicionar app Android**
   - Package name: `com.lavarapido.lavarapido`
4. Baixe **`google-services.json`**
5. Substitua o arquivo:
   `app/android/app/google-services.json`
   (apague o placeholder e coloque o baixado)

### 3) Server key (para o Supabase enviar o push)
1. Firebase → ⚙️ Project settings → **Cloud Messaging**
2. Se aparecer **Cloud Messaging API (Legacy)**, ative e copie a **Server key**
3. No Supabase → **Edge Functions** → **Secrets**:
   - Nome: `FCM_SERVER_KEY`
   - Valor: a Server key

### 4) Publicar a função `send-push`
No painel Supabase → **Edge Functions** → Create function `send-push`  
Cole o código de `supabase/functions/send-push/index.ts` e faça o deploy.

(Ou via CLI: `supabase functions deploy send-push`)

### 5) Gerar APK de novo
Depois do `google-services.json` real, gere o APK outra vez e instale no celular.

### 6) Teste
1. Abra o app **como cliente** e permita notificações
2. Feche o app por completo (remover da lista de recentes)
3. No admin, mude o status da lavagem ou envie um comunicado
4. O aviso deve **descer na barra do celular** sem abrir o app

## Se não aparecer
- Confirme em Supabase → Table `device_tokens` se o cliente tem um token **longo** (não começa com `pending-`)
- Confirme que a Edge Function `send-push` existe e o secret `FCM_SERVER_KEY` está certo
- Nas configurações do Android do app: Notificações = permitidas

## Resumo
| Situação | Funciona hoje? |
|----------|----------------|
| App aberto | Sim (popup local) |
| App fechado | Só depois do Firebase real + `send-push` + APK novo |
