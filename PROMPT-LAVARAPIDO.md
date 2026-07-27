# Prompt de desenvolvimento — App LavaRápido

Cole este documento inteiro em um agente de IA (Cursor, etc.) e peça: **"Implemente este prompt"** ou **"Gere o protótipo visual das telas descritas"**.

---

## Papel do agente

Você é um product designer + engenheiro mobile sênior. Sua tarefa é projetar e/ou implementar o aplicativo **LavaRápido**, um sistema de controle de lava-jato com painel operacional e portal do cliente, multiplataforma (Android e iPhone), com banco de dados na nuvem.

Responda e implemente sempre em **português (Brasil)** na interface e na documentação do produto.

---

## Visão do produto

O LavaRápido permite que o dono/atendente do lava-jato:

- cadastre clientes e veículos;
- gerencie serviços e preços;
- marque e controle horários em uma agenda;
- atualize o status do serviço (agendado → em andamento → pronto → entregue);
- salve fotos do carro (antes/depois);
- envie mensagens no WhatsApp ao cliente;
- configure o nome e a logo da empresa.

E permite que o **cliente**:

- entre no app (login);
- marque horário na agenda;
- acompanhe se o serviço já iniciou ou se o carro está pronto;
- veja fotos do seu veículo quando disponíveis.

O branding (nome + logo) configurado pelo admin deve aparecer no splash, cabeçalhos e área do cliente.

---

## Stack obrigatória (MVP)

| Camada | Tecnologia |
|--------|------------|
| App mobile | **Flutter** (Android + iOS) |
| Backend / DB | **Supabase** (Auth, Postgres, Storage, Realtime) |
| WhatsApp (MVP) | Link `https://wa.me/55XXXXXXXXXXX?text=...` com mensagem pré-preenchida |
| WhatsApp (evolução) | WhatsApp Business API (apenas documentar no README; não implementar no MVP) |

Não use Firebase neste MVP. Não use React Native.

---

## Personas

### 1. Admin / atendente
Funcionário ou dono do lava-jato. Acesso total: clientes, agenda, serviços, preços, fotos, WhatsApp, configuração da empresa.

### 2. Cliente
Dono do veículo. Acesso limitado: ver/criar próprios agendamentos, ver status e fotos do próprio carro, ver branding da empresa.

---

## Funcionalidades detalhadas

### 1. Autenticação
- Login por e-mail e senha (Supabase Auth).
- Papéis: `admin` e `cliente` (campo `role` no perfil).
- Após login, redirecionar para home conforme o papel.
- Cadastro de cliente pode ser feito pelo admin ou pelo próprio cliente (auto-cadastro com role `cliente`).

### 2. Cadastro de clientes
Campos mínimos:
- nome completo;
- telefone (WhatsApp);
- e-mail (opcional se já vinculado ao auth);
- placa do veículo;
- modelo / marca do veículo;
- observações (opcional).

### 3. Catálogo de serviços e valores
- CRUD de serviços: nome, descrição curta, duração estimada (minutos), preço (R$).
- Exemplos: Lavagem simples, Lavagem completa, Higienização interna, Polimento.
- Serviços ativos aparecem na marcação de agenda (admin e cliente).

### 4. Agenda
- Visualização por dia (principal) e lista dos próximos dias.
- Horário de funcionamento configurável (ex.: 08:00–18:00) e intervalo de slots (ex.: 30 ou 60 min).
- Marcar, remarcar e cancelar agendamento.
- Bloquear horários (intervalo indisponível).
- Impedir conflito: não permitir dois agendamentos no mesmo slot (exceto se houver regra explícita de múltiplas vagas — no MVP: **1 vaga por slot**).
- Admin pode criar agendamento para qualquer cliente; cliente só para si.

### 5. Status do serviço
Fluxo obrigatório:

`agendado` → `em_andamento` → `pronto` → `entregue`

- Também permitir `cancelado`.
- Admin altera o status na tela de detalhe.
- Cliente vê o status em tempo real (Supabase Realtime) na home e no detalhe.
- Ao mudar status, oferecer botão para abrir WhatsApp com mensagem pronta (ex.: “Seu carro já está pronto para retirada!”).

### 6. Fotos do carro
- Upload de fotos (câmera ou galeria) vinculadas ao agendamento.
- Tipos: `antes`, `depois`, `outro`.
- Armazenar no **Supabase Storage**; salvar URL na tabela de fotos.
- Cliente só vê fotos dos próprios agendamentos; admin vê todas.

### 7. WhatsApp
- Usar o telefone do cliente e/ou o WhatsApp comercial da empresa.
- Botões contextuais:
  - “Avisar que iniciou”
  - “Avisar que está pronto”
  - “Mensagem livre” (abre com texto base editável na URL)
- Formato: `wa.me` com `text` URL-encoded. Não integrar API paga no MVP.

### 8. Configuração da empresa (somente admin)
Tela **Configurações** com:
- **Nome da empresa** (texto obrigatório);
- **Logo da empresa** (upload PNG/JPG; preview; botão “Alterar logo”);
- Telefone WhatsApp comercial;
- Endereço / mensagem de boas-vindas (opcional);
- Horário de funcionamento e duração do slot (para a agenda).

Regras:
- Só `admin` pode editar.
- Nome e logo devem refletir imediatamente no splash, login, app bar e home do cliente.
- Logo no Storage (`empresa/logo.*`); URL em `empresa_config.logo_url`.

### 9. Área do cliente
- Home: próximo agendamento + status atual do carro em destaque.
- Botão “Novo agendamento”: escolher serviço, data, horário livre, confirmar.
- Histórico de lavagens.
- Ver fotos quando o status permitir / quando existirem.
- Branding da empresa (logo + nome) visível.

---

## Telas principais (descrição visual para protótipo)

Direção visual: limpo, confiança, atmosfera de água/limpeza. Primário azul-água (`#0A7EA4` ou similar), fundo claro com leve gradiente/textura sutil (não fundo chapado único), tipografia expressiva (evitar Inter/Roboto/Arial). Sem tema roxo genérico, sem dark mode padrão, sem cards no hero, sem pills excessivos.

### T1 — Splash
- Fundo full-bleed com leve movimento de água ou gradiente.
- Logo da empresa (da config) centralizada.
- Nome da empresa abaixo, hero-level.
- Transição suave para Login (~1,5s).

### T2 — Login
- Logo + nome no topo.
- Campos e-mail e senha.
- Botão “Entrar”.
- Link “Criar conta” (cliente).
- Uma composição clara; sem cards decorativos.

### T3 — Home Admin (Agenda do dia)
- App bar com logo pequena + nome.
- Data selecionável (hoje por padrão).
- Timeline/lista de slots com cliente, serviço, status colorido.
- FAB ou CTA “Novo agendamento”.
- Bottom nav: Agenda | Clientes | Serviços | Configurações.

### T4 — Clientes (Admin)
- Lista pesquisável (nome, placa, telefone).
- Tap → detalhe / editar.
- CTA “Novo cliente”.

### T5 — Serviços e preços (Admin)
- Lista de serviços com preço e duração.
- Formulário criar/editar.
- Toggle ativo/inativo.

### T6 — Detalhe do agendamento (Admin)
- Dados do cliente e veículo.
- Serviço e horário.
- Seletor de status (fluxo).
- Galeria de fotos + “Adicionar foto”.
- Botões WhatsApp por contexto.
- Remarcar / Cancelar.

### T7 — Configurações da empresa (Admin)
- Preview da logo (grande).
- Botão “Alterar logo”.
- Campo “Nome da empresa”.
- Campo WhatsApp comercial.
- Horário de funcionamento / slot.
- Botão “Salvar”.
- Feedback de sucesso.

### T8 — Home Cliente
- Header com logo + nome da empresa.
- Bloco principal: “Seu carro” com status grande (ex.: Em andamento / Pronto).
- Próximo horário e serviço.
- CTA “Agendar lavagem”.
- Atalho para histórico.

### T9 — Novo agendamento (Cliente)
- Passos: Serviço → Data → Horário disponível → Confirmar.
- Mostrar preço e duração.
- Confirmação clara com resumo.

### T10 — Detalhe / status (Cliente)
- Status em destaque.
- Fotos (se houver).
- Dados do agendamento.
- Sem ações administrativas.

---

## Modelo de dados (Supabase / Postgres)

### `profiles`
- `id` uuid PK (FK auth.users)
- `role` text (`admin` | `cliente`)
- `nome` text
- `telefone` text
- `created_at` timestamptz

### `clientes`
- `id` uuid PK
- `user_id` uuid nullable FK profiles (se tiver login)
- `nome` text
- `telefone` text
- `email` text nullable
- `placa` text
- `modelo` text
- `observacoes` text nullable
- `created_at` timestamptz

### `servicos`
- `id` uuid PK
- `nome` text
- `descricao` text nullable
- `duracao_minutos` int
- `preco` numeric(10,2)
- `ativo` boolean default true

### `empresa_config`
- `id` uuid PK (uma linha ativa)
- `nome` text not null
- `logo_url` text nullable
- `whatsapp` text nullable
- `endereco` text nullable
- `mensagem_boas_vindas` text nullable
- `hora_abertura` time
- `hora_fechamento` time
- `slot_minutos` int default 60
- `updated_at` timestamptz

### `agendamentos`
- `id` uuid PK
- `cliente_id` uuid FK clientes
- `servico_id` uuid FK servicos
- `inicio` timestamptz
- `fim` timestamptz
- `status` text (`agendado` | `em_andamento` | `pronto` | `entregue` | `cancelado`)
- `criado_por` uuid FK profiles
- `observacoes` text nullable
- `created_at` timestamptz

### `bloqueios_agenda`
- `id` uuid PK
- `inicio` timestamptz
- `fim` timestamptz
- `motivo` text nullable

### `fotos_agendamento`
- `id` uuid PK
- `agendamento_id` uuid FK agendamentos
- `tipo` text (`antes` | `depois` | `outro`)
- `url` text
- `created_at` timestamptz

### Políticas (RLS) — resumo
- Admin: CRUD amplo nas tabelas de negócio.
- Cliente: ler/escrever apenas próprios `agendamentos` (via `clientes.user_id`); ler `servicos` ativos; ler `empresa_config`; ler próprias fotos.
- `empresa_config`: leitura pública autenticada; escrita só admin.

### Storage buckets
- `logos` — logo da empresa
- `fotos-carros` — fotos dos agendamentos

---

## Regras de negócio

1. Um slot = no máximo 1 agendamento ativo (não cancelado).
2. Cliente não agenda no passado nem em horário bloqueado.
3. Só admin altera status e configura empresa (nome, logo, WhatsApp, horários).
4. Mudança de status não envia WhatsApp automaticamente no MVP — apenas oferece o botão para abrir o app WhatsApp.
5. Preços sempre em BRL formatados (`R$ 49,90`).
6. Placa normalizada (maiúsculas, sem espaços extras).
7. Realtime: cliente recebe atualização de status sem precisar puxar para atualizar.

---

## Estrutura sugerida do projeto Flutter

```
lib/
  main.dart
  app.dart
  core/           # tema, rotas, constantes, widgets base
  data/           # repositórios Supabase
  models/
  features/
    auth/
    agenda/
    clientes/
    servicos/
    agendamentos/
    fotos/
    configuracoes/
    cliente_home/
  l10n/           # strings pt-BR
```

Usar navegação clara (go_router ou Navigator 2.0). Tema com CSS-equivalente via `ThemeData` + variáveis de cor nomeadas.

---

## Critérios de aceite do MVP

- [ ] App roda em Android e iOS (Flutter).
- [ ] Login com papéis admin e cliente.
- [ ] Admin cadastra cliente, serviço com preço, e marca horário na agenda.
- [ ] Conflito de horário é bloqueado.
- [ ] Admin altera status do serviço; cliente vê o status atualizado.
- [ ] Admin envia/abre WhatsApp com mensagem contextual.
- [ ] Admin faz upload de fotos do carro; cliente visualiza.
- [ ] Admin configura **nome** e **logo** da empresa; splash, login e home do cliente refletem a mudança.
- [ ] Cliente consegue agendar serviço em horário livre e ver se o carro iniciou / está pronto.
- [ ] Dados persistidos no Supabase (nuvem).

---

## Ordem de implementação sugerida

1. Projeto Flutter + tema + rotas + splash/login mock.
2. Supabase: schema, RLS, Auth, seeds (1 admin, serviços exemplo, `empresa_config`).
3. Configurações da empresa (nome + logo).
4. CRUD clientes e serviços.
5. Agenda + agendamentos + regras de slot.
6. Status + Realtime na home do cliente.
7. Fotos (Storage).
8. Botões WhatsApp `wa.me`.
9. Fluxo completo do cliente (agendar + acompanhar).
10. Polimento visual e testes manuais do checklist.

---

## Instruções finais para o agente

1. Siga esta especificação sem inventar features fora do MVP (pagamentos online, fidelidade, multi-loja, etc.).
2. Priorize um fluxo utilizável de ponta a ponta.
3. Se for só protótipo visual: implemente as telas T1–T10 com navegação clicável e dados mockados, já mostrando logo/nome editáveis na tela de Configurações.
4. Se for implementação completa: entregue código Flutter + SQL de schema Supabase + README de setup.
5. UI em português do Brasil; código e commits em linguagem consistente com o repositório.
6. Branding dinâmico a partir de `empresa_config` — nunca hardcodar o nome/logo finais além de um fallback “LavaRápido”.
