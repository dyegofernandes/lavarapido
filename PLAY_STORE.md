# Publicar Pepedo na Google Play (sem “fonte desconhecida”)

Clientes que instalam **pela Play Store** não veem o aviso de fonte desconhecida.
O arquivo para enviar é o **AAB** (não o APK).

## Arquivos gerados

| Arquivo | Uso |
|---------|-----|
| `c:\lavarapido\Pepedo.aab` | Enviar na Play Console |
| `app\android\app\pepedo-upload.jks` | Keystore de assinatura (NÃO perder) |
| `app\android\key.properties` | Senhas usadas no build (já no `.gitignore`) |
| `app\android\pepedo-signing-backup.txt` | Backup das senhas — copie para um pendrive/cofre |

**Sem o `.jks` e as senhas você não consegue atualizar o app na loja.**

Pacote do app: `com.lavarapido.lavarapido`  
Nome sugerido: **Pepedo Estética**

---

## Checklist Play Console

### 1) Conta
1. Abra https://play.google.com/console  
2. Pague a taxa única (~US$ 25) e complete o cadastro do desenvolvedor

### 2) Criar o app
1. **Criar app** → nome **Pepedo Estética**  
2. Idioma padrão: Português (Brasil)  
3. App / gratuito (ou pago, se preferir)  
4. Aceite as declarações

### 3) Ficha da loja (obrigatório)
Preencha em **Presença na loja**:
- Descrição curta e completa
- Ícone 512×512 (pode exportar do launcher Pepedo)
- Feature graphic 1024×500
- Capturas de tela de celular (mín. 2)
- Categoria (ex.: Estilo de vida / Negócios)
- E-mail de contato
- **Política de privacidade** (URL pública — obrigatória se usa login/dados)

### 4) Conteúdo do app
Complete os questionários:
- Classificação etária
- Público-alvo
- Segurança dos dados (Data safety)
- Anúncios (sim/não)

### 5) Enviar o AAB (teste interno primeiro)
1. **Teste e lançamento** → **Teste interno** → Criar versão  
2. Upload de `c:\lavarapido\Pepedo.aab`  
3. Adicione e-mails dos testadores  
4. Ative o teste e compartilhe o link da Play  

Quem instalar por esse link **não** vê “fonte desconhecida”.

### 6) Produção
Quando estiver ok no teste interno:
1. **Produção** → Criar versão  
2. Use o mesmo AAB (ou um novo com `versionCode` maior)  
3. Envie para revisão da Google (pode levar de horas a alguns dias)

---

## Atualizar o app depois

1. Em `app/pubspec.yaml`, aumente a versão, ex.: `1.0.1+2`  
   (`1.0.1` = nome, `2` = versionCode — o número após `+` deve subir sempre)
2. Gere de novo:
   ```bash
   cd app
   flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
   ```
3. Envie o novo AAB na Play Console

## Lembrete
- Continuar mandando **APK** por WhatsApp/Drive → o aviso de fonte desconhecida **volta** (normal).
- iPhone é outro processo (App Store + Mac).
