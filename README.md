# PokerIdeias

## Descricao geral

PokerIdeias e uma aplicacao Flutter integrada ao Supabase que transforma desafios de produtividade, criatividade, foco e bem-estar em uma experiencia gamificada inspirada em poker. O usuario autenticado saca cartas de desafio, executa a atividade proposta, envia uma foto como prova e recebe XP, nivel, streak e bonus de jackpot conforme as regras do sistema.

## Problema de negocio

Pessoas e equipes frequentemente abandonam rotinas de execucao por falta de incentivo, visibilidade de progresso e rituais simples de acompanhamento. O PokerIdeias resolve esse problema usando uma mecanica de desafios curtos, recompensa imediata e historico de progresso para estimular consistencia e engajamento.

## Objetivos principais

- Oferecer uma experiencia mobile/web simples para sortear desafios.
- Controlar limite de saques para manter equilibrio da gamificacao.
- Registrar prova visual de conclusao dos desafios.
- Aplicar XP, nivel, streak e bonus de forma transacional no banco.
- Manter historico de desafios pagos por usuario.
- Organizar o frontend em MVVM para facilitar manutencao e evolucao.

---

# Arquitetura da Solucao

## Visao geral

A solucao usa uma arquitetura cliente-servidor com Flutter no frontend e Supabase como backend gerenciado. O aplicativo consome Auth, Database, Storage e RPCs PostgreSQL por meio do SDK `supabase_flutter`.

```mermaid
flowchart LR
  User[Usuario] --> View[Flutter Pages / Views]
  View --> VM[ViewModels - ChangeNotifier]
  VM --> Service[SupabaseService]
  Service --> Auth[Supabase Auth]
  Service --> DB[(PostgreSQL / Supabase DB)]
  Service --> Storage[Supabase Storage]
  DB --> RPC[Funcoes RPC / Triggers]
```

## Padroes arquiteturais utilizados

| Padrao | Aplicacao no projeto |
| --- | --- |
| MVVM | `pages/` representam Views, `mvvm/` concentra estado e regras de apresentacao. |
| Provider | Injecao de dependencias e notificacao reativa por `ChangeNotifier`. |
| Service Layer | `SupabaseService` centraliza acesso ao Supabase e conversao de respostas. |
| DTO / Model | Classes em `models/` representam contratos entre app e backend. |
| RPC no banco | Regras criticas de negocio rodam em funcoes PostgreSQL transacionais. |

## Justificativas das decisoes arquiteturais

- **MVVM** reduz acoplamento entre tela, estado e regra de apresentacao.
- **Provider** e suficiente para o escopo atual, com baixa complexidade operacional.
- **SupabaseService** evita espalhar queries/RPCs por varias telas.
- **RPCs e triggers** garantem consistencia de regras sensiveis, como limite diario, pagamento unico do desafio ativo e aplicacao de XP.
- **RLS** protege dados por usuario diretamente no banco.

## Fluxo de comunicacao entre modulos

```mermaid
sequenceDiagram
  participant U as Usuario
  participant P as Page
  participant VM as ViewModel
  participant S as SupabaseService
  participant SB as Supabase

  U->>P: Interage com a UI
  P->>VM: Chama acao de tela
  VM->>S: Solicita operacao de dados
  S->>SB: Executa Auth / RPC / Storage / Query
  SB-->>S: Retorna payload
  S-->>VM: Retorna Model
  VM->>VM: Atualiza estado
  VM-->>P: notifyListeners()
  P-->>U: Re-renderiza interface
```

---

# Estrutura do Projeto

```text
lib/
  config/
  models/
  mvvm/
  pages/
  services/
  themes/
  widgets/
supabase/
  migrations/
  schema.sql
test/
web/
windows/
```

## Responsabilidade dos diretorios

| Diretorio | Responsabilidade |
| --- | --- |
| `lib/config` | Configuracoes e excecoes compartilhadas. |
| `lib/models` | Modelos de dominio e DTOs retornados pelo Supabase. |
| `lib/mvvm` | ViewModels por tela/contexto funcional. |
| `lib/pages` | Telas Flutter e composicao visual. |
| `lib/services` | Integracao com Supabase e camada de dados. |
| `lib/themes` | Cores e tema visual global. |
| `lib/widgets` | Componentes reutilizaveis, como a carta de desafio. |
| `supabase/schema.sql` | Estrutura consolidada do banco. |
| `supabase/migrations` | Evolucao versionada do banco e regras SQL. |
| `test` | Testes automatizados Flutter. |
| `web` e `windows` | Artefatos e configuracoes de plataforma. |

## Convencoes adotadas

- Arquivos Dart em `snake_case`.
- Uma ViewModel por tela ou contexto funcional independente.
- Comentarios curtos e objetivos em portugues.
- Mensagens de UI sem acentos em varios pontos para evitar problemas de encoding ja observados no projeto.
- Migrations nomeadas no formato `YYYYMMDDHHMMSS_descricao.sql`.
- Timestamp da migration nao deve ser alterado depois de aplicado em ambientes compartilhados.

---

# Tecnologias Utilizadas

| Categoria | Tecnologia |
| --- | --- |
| Linguagem | Dart, SQL/PLpgSQL |
| Framework | Flutter |
| Estado / DI | Provider, ChangeNotifier |
| Backend | Supabase |
| Banco de dados | PostgreSQL |
| Autenticacao | Supabase Auth |
| Storage | Supabase Storage bucket `proofs` |
| Bibliotecas | `supabase_flutter`, `image_picker`, `flip_card`, `provider` |
| Qualidade | `flutter_lints`, `analysis_options.yaml` |
| Plataformas presentes | Web e Windows; Flutter permite expansao para Android/iOS |

---

# Requisitos

## Requisitos Funcionais

| Codigo | Funcionalidade | Status |
| --- | --- | --- |
| RF01 | Cadastro de usuario com nome, apelido, e-mail e senha. | Implementado |
| RF02 | Login com e-mail e senha. | Implementado |
| RF03 | Roteamento inicial por sessao autenticada. | Implementado |
| RF04 | Logout do usuario autenticado. | Implementado |
| RF05 | Visualizacao de saudacao com apelido/nome/e-mail. | Implementado |
| RF06 | Visualizacao de nivel, XP, streak e saques restantes. | Implementado |
| RF07 | Sorteio de carta de desafio aleatoria ativa. | Implementado |
| RF08 | Limite de 3 saques a cada 24 horas. | Implementado |
| RF09 | Persistencia da carta ativa nao paga. | Implementado |
| RF10 | Restauracao de carta ativa ao reabrir a Home. | Implementado |
| RF11 | Upload de foto como prova de conclusao. | Implementado |
| RF12 | Aplicacao de XP e nivel apos envio de prova. | Implementado |
| RF13 | Bonus jackpot de 50 XP a cada streak multiplo de 3. | Implementado |
| RF14 | Prevencao de pagamento duplicado do mesmo saque. | Implementado |
| RF15 | Historico de desafios pagos agrupado por carta. | Implementado |
| RF16 | Edicao de nome e apelido do perfil. | Implementado |
| RF17 | Feedback visual de sucesso, erro, aviso e informacao. | Implementado |

## Requisitos Nao Funcionais

| Categoria | Requisito | Situacao atual |
| --- | --- | --- |
| Seguranca | Autenticacao obrigatoria para dados protegidos. | Atendida via Supabase Auth e RLS. |
| Seguranca | Isolamento de dados por usuario. | Atendido por policies em tabelas e storage. |
| Performance | Consultas principais por RPC e indices em colunas de acesso. | Atendido parcialmente. |
| Escalabilidade | Backend gerenciado e regras transacionais no PostgreSQL. | Atendido para escopo atual. |
| Manutenibilidade | Separacao MVVM por tela/contexto. | Em andamento e ja aplicada a Home, Login, Perfil e Historico. |
| Observabilidade | Logs, metricas e tracing. | Nao implementado; lacuna planejada. |
| Qualidade | Testes automatizados. | Cobertura inicial minima. |

---

# Modelo de Dominio

## Entidades principais

| Entidade | Origem | Descricao |
| --- | --- | --- |
| Usuario | `auth.users` | Usuario autenticado pelo Supabase Auth. |
| Carta / Desafio | `public.cards` | Desafio sorteavel com titulo, descricao, categoria e XP. |
| Progresso | `public.user_progress` | XP atual, nivel, streak, ultima carta ativa e ultima conclusao. |
| Saque | `public.user_draws` | Registro de carta sacada pelo usuario. |
| Prova | `public.proofs` | Evidencia visual enviada para pagar/concluir desafio. |
| Historico Pago | RPC `get_paid_challenge_history` | Visao consolidada dos desafios pagos pelo usuario. |

## Relacionamentos

```mermaid
flowchart LR
  auth["auth.users"]
  progress["user_progress"]
  draws["user_draws"]
  proofs["proofs"]
  cards["cards"]

  auth --> progress
  auth --> draws
  auth --> proofs
  cards --> draws
  cards --> proofs
  cards --> progress
```

## Regras de negocio

- Somente usuarios autenticados acessam a experiencia principal.
- Apenas cartas ativas podem ser sorteadas.
- O usuario pode sacar no maximo 3 cartas em uma janela movel de 24 horas.
- Ao sacar uma carta, `user_progress.last_card_id` passa a apontar para o desafio ativo.
- So e possivel pagar a carta atualmente ativa.
- Nao e permitido pagar duas vezes o mesmo saque.
- A prova e salva no bucket `proofs` em uma pasta com o ID do usuario.
- Ao pagar um desafio:
  - a prova e registrada em `public.proofs`;
  - XP da carta e aplicado;
  - streak e recalculado;
  - bonus de 50 XP e concedido quando o streak e multiplo de 3;
  - XP excedente vira progressao de nivel;
  - `last_card_id` e limpo.

---

# Fluxos de Negocio

## Login e cadastro

```mermaid
flowchart TD
  start["Usuario abre app"] --> session{"Existe sessao ativa?"}
  session --> yesSession["Sim"]
  session --> noSession["Nao"]
  yesSession --> home["HomePage"]
  noSession --> login["LoginPage"]
  login --> mode{"Modo do formulario"}
  mode --> loginMode["Login"]
  mode --> signupMode["Cadastro"]
  loginMode --> signIn["signInWithPassword"]
  signupMode --> signUp["signUp com metadados"]
  signIn --> authenticated{"Usuario autenticado?"}
  signUp --> authenticated
  authenticated --> yesAuth["Sim"]
  authenticated --> noAuth["Nao"]
  yesAuth --> home
  noAuth --> confirmEmail["Mensagem de confirmacao de e-mail"]
```

## Saque de carta

```mermaid
flowchart TD
  bootstrap["Home bootstrap"] --> load["Carrega progresso e limite"]
  load --> restore["Restaura carta ativa nao paga"]
  restore --> clickDraw["Usuario clica em Sacar Carta"]
  clickDraw --> limitStatus["RPC get_draw_limit_status"]
  limitStatus --> canDraw{"Pode sacar?"}
  canDraw --> noDraw["Nao"]
  canDraw --> yesDraw["Sim"]
  noDraw --> limitFeedback["Feedback de limite"]
  yesDraw --> randomCard["RPC get_random_card"]
  randomCard --> drawRecord["Insere registro em user_draws"]
  drawRecord --> activeCard["Atualiza last_card_id"]
  activeCard --> reveal["Revela carta na UI"]
```

## Pagamento de desafio com foto

```mermaid
flowchart TD
  capture["Usuario captura foto"] --> upload["Upload para Storage proofs"]
  upload --> publicUrl["Obtem publicUrl"]
  publicUrl --> submitProof["RPC submit_proof_and_apply_xp"]
  submitProof --> activeValid{"Carta ativa valida?"}
  activeValid --> invalidCard["Nao"]
  activeValid --> validCard["Sim"]
  invalidCard --> friendlyError["Erro amigavel"]
  validCard --> duplicated{"Ja existe prova do saque?"}
  duplicated --> duplicatedYes["Sim"]
  duplicated --> duplicatedNo["Nao"]
  duplicatedYes --> friendlyError
  duplicatedNo --> insertProof["Insere registro em proofs"]
  insertProof --> rewards["Aplica XP, nivel, streak e bonus"]
  rewards --> clearCard["Limpa last_card_id"]
  clearCard --> success["Atualiza Home e feedback de sucesso"]
```

## Historico

```mermaid
flowchart TD
  openHistory["HistoryPage abre"] --> refresh["HistoryViewModel refreshPaidChallengeHistory"]
  refresh --> rpcHistory["RPC get_paid_challenge_history"]
  rpcHistory --> groupCards["Agrupa provas por carta do usuario"]
  groupCards --> payload["Retorna ranking, XP total e vezes pagas"]
  payload --> render["Renderiza lista ou estado vazio"]
```

---

# Integracoes

## APIs internas

| Metodo / RPC | Consumidor | Responsabilidade |
| --- | --- | --- |
| `get_draw_limit_status` | `SupabaseService.getDrawLimitStatus` | Retorna saques usados, restantes, permissao e reset. |
| `get_random_card` | `SupabaseService.fetchRandomCard` | Sorteia uma carta ativa respeitando limite. |
| `submit_proof_and_apply_xp` | `SupabaseService.uploadProof` | Registra prova e aplica XP/streak/nivel. |
| `get_paid_challenge_history` | `SupabaseService.fetchPaidChallengeHistory` | Retorna historico agrupado por carta paga. |

## Servicos de terceiros

| Servico | Uso |
| --- | --- |
| Supabase Auth | Cadastro, login, sessao e metadados de perfil. |
| Supabase Database | Persistencia relacional e regras SQL. |
| Supabase Storage | Armazenamento das provas no bucket `proofs`. |
| Camera/Galeria do dispositivo | Captura da imagem via `image_picker`. |

## Protocolos

- HTTPS para comunicacao com Supabase.
- WebSocket/stream interno do Supabase Auth para mudancas de sessao.
- SQL/RPC via SDK Supabase.

---

# Banco de Dados

## Estrutura logica

O banco usa PostgreSQL no Supabase com RLS habilitado nas tabelas da aplicacao. Regras sensiveis sao executadas por triggers e funcoes `security definer` com `search_path = public`.

## Principais tabelas

| Tabela | Finalidade |
| --- | --- |
| `public.cards` | Catalogo de desafios ativos/inativos. |
| `public.user_progress` | Estado gamificado atual do usuario. |
| `public.user_draws` | Historico de saques de cartas. |
| `public.proofs` | Provas enviadas para conclusao dos desafios. |
| `storage.objects` | Arquivos das provas no bucket `proofs`. |

## Indices

| Indice | Finalidade |
| --- | --- |
| `idx_cards_active` | Filtrar cartas ativas. |
| `idx_user_draws_user_drawn_at` | Consultar saques recentes por usuario. |
| `idx_proofs_user_submitted_at` | Consultar provas recentes por usuario. |

## Funcoes e triggers

| Funcao / Trigger | Finalidade |
| --- | --- |
| `ensure_user_progress` | Cria progresso inicial ao criar usuario. |
| `trg_on_auth_user_created_progress` | Executa `ensure_user_progress`. |
| `enforce_daily_draw_limit` | Impede mais de 3 saques em 24h. |
| `trg_enforce_daily_draw_limit` | Executa validacao antes de inserir saque. |
| `get_draw_limit_status` | Calcula limite e proximo reset. |
| `get_random_card` | Sorteia carta ativa. |
| `submit_proof_and_apply_xp` | Registra prova e aplica recompensas. |
| `get_paid_challenge_history` | Retorna historico consolidado. |

## Estrategia de versionamento de banco

- O estado consolidado esta em `supabase/schema.sql`.
- Evolucoes incrementais ficam em `supabase/migrations`.
- Migrations usam timestamp como identificador principal.
- Depois de aplicada em ambiente compartilhado, a migration nao deve ter seu timestamp alterado.
- Alteracoes futuras devem ser feitas por novas migrations, nao por edicao retroativa de migrations ja aplicadas.

| Migration | Objetivo |
| --- | --- |
| `20260504120000_fix_submit_proof_streak_ambiguity.sql` | Corrige ambiguidade na regra de streak/prova. |
| `20260507120000_add_last_card_id_to_user_progress.sql` | Adiciona carta ativa no progresso. |
| `20260508120000_prevent_duplicate_challenge_payment.sql` | Impede pagamento duplicado do desafio ativo. |
| `20260508123000_rollover_xp_on_level_up.sql` | Ajusta rollover de XP ao subir nivel. |
| `20260508130000_normalize_existing_xp_progress.sql` | Normaliza progresso existente para XP menor que 100. |
| `20260514120000_add_paid_challenge_history_rpc.sql` | Cria RPC inicial de historico. |
| `20260514123000_include_current_user_in_paid_history.sql` | Inclui usuario atual no historico. |
| `20260514124500_scope_paid_history_to_current_user.sql` | Escopa historico ao usuario autenticado. |
| `20260521120000_group_paid_history_by_card.sql` | Agrupa historico por carta paga. |
| `20260521123000_add_more_challenge_cards.sql` | Adiciona novas cartas seed. |

---

# Padroes de Desenvolvimento

## SOLID

| Principio | Aplicacao |
| --- | --- |
| SRP | ViewModels separados por tela: Home, Login, Perfil e Historico. |
| OCP | Novas telas podem receber novos ViewModels sem alterar as existentes. |
| LSP | Modelos e ViewModels usam contratos simples sem hierarquias problematicas. |
| ISP | Cada View consome apenas o ViewModel necessario. |
| DIP | Views dependem de abstracoes reativas via Provider; ViewModels recebem servicos/clientes por construtor. |

## GoF

| Padrao | Aplicacao |
| --- | --- |
| Observer | `ChangeNotifier` + `Provider` notificam mudancas para as Views. |
| Facade | `SupabaseService` simplifica acesso ao Supabase. |
| Factory Method | Construtores `fromMap` criam modelos a partir de payloads remotos. |

## GRASP

| Padrao | Aplicacao |
| --- | --- |
| Controller | ViewModels coordenam eventos vindos da UI. |
| Information Expert | `SupabaseService` conhece contratos de dados remotos. |
| Low Coupling | Views nao acessam diretamente RPCs de negocio. |
| High Cohesion | Cada ViewModel concentra um contexto funcional especifico. |
| Pure Fabrication | `SupabaseService` existe para reduzir acoplamento com SDK externo. |

## Convencoes de codigo

- Evitar regra de negocio diretamente nas `pages`.
- Manter `TextEditingController` dentro da View.
- Centralizar chamadas Supabase no Service quando forem regras de dominio.
- Usar `notifyListeners()` somente apos mudancas relevantes de estado.
- Preferir mensagens amigaveis para erros esperados de Auth, Storage e PostgREST.

---

# Seguranca

## Controle de autenticacao

- Supabase Auth gerencia cadastro, login, logout e sessao.
- `StreamBuilder<AuthState>` decide a tela inicial com base na sessao atual.
- Operacoes protegidas verificam usuario autenticado no client e no banco.

## Controle de autorizacao

- RLS habilitado em `cards`, `user_progress`, `user_draws` e `proofs`.
- Policies restringem leitura/escrita de dados ao `auth.uid()`.
- Storage permite upload/leitura apenas na pasta do proprio usuario.

## Tratamento de dados sensiveis

- Senhas sao tratadas pelo Supabase Auth; o app nao persiste senha localmente.
- Provas ficam no bucket `proofs`, atualmente criado como publico em `schema.sql`, mas com policies para operacoes autenticadas. Revisar exposicao publica antes de producao sensivel.
- O projeto atual inicializa Supabase com URL e anon key hardcoded em `main.dart`; para producao, recomenda-se migrar para `--dart-define` usando `SupabaseConfig`.

## Boas praticas adotadas

- Uso de RLS e policies.
- Regras criticas no banco.
- Validacao de desafio ativo antes de pagamento.
- Prevencao de pagamentos duplicados.
- Limite diario validado no client e reforcado por trigger.

---

# Estrategia de Testes

## Estado atual

Existe um teste minimo em `test/widget_test.dart` que valida a construcao de `PokerIdeiasApp`.

## Testes unitarios recomendados

- `LoginViewModel`: alternancia de modo, validacoes e estados de erro.
- `ProfileViewModel`: validacoes, fluxo de salvar e tratamento de AuthException.
- `HomeViewModel`: bootstrap, limite, saque, upload e feedback.
- `HistoryViewModel`: carregamento, estado vazio e erro.
- Models: `fromMap` e `copyWith`.

## Testes de integracao recomendados

- `SupabaseService` com Supabase local ou ambiente de teste.
- RPC `submit_proof_and_apply_xp`.
- RPC `get_paid_challenge_history`.
- Policies de RLS por usuario.

## Testes end-to-end recomendados

- Cadastro/login.
- Saque de carta.
- Upload de prova.
- Verificacao de XP/streak.
- Historico.
- Edicao de perfil.

## Cobertura esperada

| Camada | Meta recomendada |
| --- | --- |
| ViewModels | Alta, acima de 80%. |
| Models | Alta, acima de 90%. |
| Service | Media/alta com mocks ou Supabase local. |
| UI | Fluxos criticos cobertos por widget/e2e. |

---

# Instalacao e Execucao

## Pre-requisitos

- Flutter SDK compativel com Dart `>=3.4.0 <4.0.0`.
- Conta/projeto Supabase.
- Supabase CLI para aplicar migrations.
- Dispositivo/emulador ou navegador para execucao Flutter.

## Configuracao do ambiente

1. Instalar dependencias:

```bash
flutter pub get
```

2. Configurar Supabase:

```bash
supabase login
supabase link --project-ref <project-ref>
supabase db push
```

3. Confirmar bucket e policies:

- Bucket: `proofs`
- Public: `true` no schema atual
- Policies de upload/leitura por pasta do usuario

## Variaveis de ambiente

O arquivo `lib/config/supabase_config.dart` define:

```dart
SUPABASE_URL
SUPABASE_ANON_KEY
```

Estado atual: `main.dart` ainda usa URL e anon key diretamente no codigo. Para uso profissional, recomenda-se alterar a inicializacao para:

```dart
await Supabase.initialize(
  url: SupabaseConfig.url,
  anonKey: SupabaseConfig.anonKey,
);
```

e executar com:

```bash
flutter run \
  --dart-define=SUPABASE_URL=<url> \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

## Execucao local

```bash
flutter run
```

Execucao por plataforma:

```bash
flutter run -d chrome
flutter run -d windows
```

## Testes

```bash
flutter test
```

Analise estatica:

```bash
flutter analyze
```

Observacao: em execucoes recentes neste ambiente, `dart analyze`/`flutter analyze` ficaram presos ate timeout; verificar instalacao do SDK, cache do Flutter e resolucao de dependencias se isso persistir.

## Build para producao

Web:

```bash
flutter build web --release
```

Windows:

```bash
flutter build windows --release
```

Android, se configurado:

```bash
flutter build apk --release
```

---

# Roadmap

## Funcionalidades concluidas

- Login e cadastro.
- Perfil editavel.
- Home gamificada com carta de desafio.
- Limite de 3 saques por 24 horas.
- Upload de prova por camera.
- XP, nivel, streak e jackpot.
- Historico de desafios pagos por carta.
- Separacao MVVM para Home, Login, Perfil e Historico.
- RLS e migrations Supabase.

## Funcionalidades em desenvolvimento

- Consolidacao do `AppViewModel` como estado global real ou remocao caso continue sem responsabilidade.
- Melhor organizacao de configuracao por ambiente.
- Expansao da cobertura de testes.

## Proximas evolucoes planejadas

- Validacao manual ou automatica de provas.
- Ranking global/por grupo.
- Notificacoes de streak e reset de saque.
- Dashboard administrativo de cartas.
- Cadastro e manutencao de categorias.
- Observabilidade com logs estruturados e metricas.
- Internacionalizacao.
- Pipeline CI/CD com testes e analise estatica.

---

# Decisoes Arquiteturais (ADR)

## ADR-001: Flutter como frontend multiplataforma

- **Contexto:** necessidade de app visual, responsivo e potencialmente mobile/web.
- **Decisao:** usar Flutter.
- **Vantagens:** base unica, UI rica, boa produtividade.
- **Desvantagens:** bundle web maior que apps web tradicionais.
- **Impacto:** permite evoluir para Android/iOS/Web/Windows com uma base comum.

## ADR-002: Supabase como backend

- **Contexto:** necessidade de Auth, banco, storage e RPCs rapidamente.
- **Decisao:** usar Supabase.
- **Vantagens:** integra Auth, PostgreSQL, Storage, RLS e SDK Flutter.
- **Desvantagens:** dependente do ecossistema Supabase.
- **Impacto:** reduz complexidade inicial e centraliza seguranca no banco.

## ADR-003: MVVM com Provider

- **Contexto:** telas estavam acumulando estado e regra de apresentacao.
- **Decisao:** separar ViewModels por contexto funcional.
- **Vantagens:** melhor testabilidade, coesao e manutencao.
- **Desvantagens:** mais arquivos e disciplina de organizacao.
- **Impacto:** `HomeViewModel`, `LoginViewModel`, `ProfileViewModel` e `HistoryViewModel` passam a representar as unidades principais de estado.

## ADR-004: Regras criticas em RPC/Trigger

- **Contexto:** limite de saque, pagamento unico e XP precisam de consistencia.
- **Decisao:** implementar regras no PostgreSQL.
- **Vantagens:** consistencia transacional e menor risco de fraude por client.
- **Desvantagens:** maior dependencia de PLpgSQL.
- **Impacto:** frontend fica mais simples e banco assume invariantes do dominio.

## ADR-005: Provas em Supabase Storage

- **Contexto:** o sistema precisa registrar imagem de comprovacao.
- **Decisao:** usar bucket `proofs`.
- **Vantagens:** integrado ao Auth/RLS e SDK.
- **Desvantagens:** exposicao publica deve ser revisada conforme sensibilidade.
- **Impacto:** upload simples pelo app e URL gravada no banco.

---

# Contribuicao

## Processo de desenvolvimento

1. Criar branch a partir da branch principal.
2. Implementar mudancas pequenas e coesas.
3. Atualizar migrations quando houver alteracao de banco.
4. Atualizar README/ADR quando houver decisao arquitetural relevante.
5. Rodar testes e analise estatica antes do Pull Request.

## Fluxo de branches

Sugestao:

```text
main
feature/<descricao>
fix/<descricao>
chore/<descricao>
docs/<descricao>
```

## Padrao de commits

Sugestao baseada em Conventional Commits:

```text
feat: adiciona historico de desafios pagos
fix: corrige calculo de streak
refactor: separa home view model
docs: atualiza README tecnico
test: adiciona testes do login view model
chore: atualiza dependencias
```

## Processo de Pull Request

- Descrever objetivo e escopo.
- Referenciar issue/tarefa, se existir.
- Incluir evidencias de teste.
- Indicar impactos em banco, RLS ou migrations.
- Solicitar revisao de pelo menos uma pessoa.

Checklist minimo:

- [ ] Codigo compila.
- [ ] Testes relevantes passam.
- [ ] Migrations revisadas.
- [ ] README/ADR atualizado quando necessario.
- [ ] Nenhuma chave sensivel foi adicionada indevidamente.

---

# Licenca

Este projeto ainda nao declara uma licenca formal no repositorio. Antes de distribuicao, publicacao ou uso comercial, definir uma licenca em arquivo `LICENSE` e atualizar esta secao.
