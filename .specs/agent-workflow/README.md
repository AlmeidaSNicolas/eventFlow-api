# Esteira multiagente de engenharia

Esta pasta é a fonte única de verdade de uma esteira multiagente que leva um
card do quadro até um PR pronto para avaliação humana, com refinamento,
implementação, QA e code review independentes. Ela é consumida por Claude Code,
Codex e por operadores humanos, e serve para qualquer projeto: a stack, os
comandos, o quadro e as integrações vêm de um único arquivo de configuração,
[`runtime.json`](runtime.json). Adaptadores de ferramenta não devem duplicar ou
alterar estas regras.

## Fluxo de ponta a ponta

```text
DISCOVERED -> REFINING -> REFINED -> CLAIM_AUTHORIZED -> CLAIMED
  -> IN_DEVELOPMENT -> DEV_READY(SHA) -> DRAFT_PR_OPEN
  -> QA_RUNNING + REVIEW_RUNNING
     -> QA_REJECTED ou REVIEW_REJECTED -> IN_DEVELOPMENT (novo SHA)
     -> QA_APPROVED + REVIEW_APPROVED -> GATES_APPROVED
  -> PR_READY -> WORKTREE_CLOSED ou WORKTREE_RETAINED
```

| Etapa | Responsável | Sai quando |
|---|---|---|
| Refinamento | dev + coordenador (ou analista designado) | escopo, critérios verificáveis, camadas, massa e decisões de negócio fechados (`REFINED`) |
| Claim | coordenador autoriza um dev | card atribuído ao operador e status confirmados por releitura |
| Desenvolvimento | desenvolvedor, em branch e worktree exclusivos | testes, lint, typecheck e build no SHA publicado; Draft PR aberto (`DRAFT_PR_OPEN`) |
| Portão de QA | QA, em worktree própria no mesmo SHA | matriz por critério medida ponta a ponta; carimbo no PR |
| Portão de review | reviewer, em worktree própria no mesmo SHA | código, contratos, performance, testes falsificados e segurança; carimbo no PR |
| Liberação | coordenador confere os dois carimbos por id; dev converte o Draft | `PR_READY` confirmado na plataforma de código |
| Encerramento | coordenador autoriza, dev remove | worktree fechado com segurança ou retido com motivo |

Todo novo commit invalida as aprovações anteriores; após cinco ciclos de
reprovação, o operador decide entre fatiar e continuar. Merge, aprovação
formal, deploy e produção ficam fora da esteira. Detalhes normativos em
[`workflow.md`](workflow.md).

## Arquivos

| Arquivo | Finalidade |
|---|---|
| `workflow.md` | guia normativo: estados, portões, handoffs, worktrees e autoridade |
| `runtime.json` | **ponto único de configuração**: projeto, comandos, quadro, capacidade, engines, modelos e isolamento |
| `roles/coordinator.md` | fila, decisões, recursos compartilhados e comunicação com o operador |
| `roles/analyst.md` | apoio ao refinamento antes do claim, quando designado |
| `roles/documentador.md` | documentação técnica e de negócio de um produto, com dúvidas à parte |
| `roles/developer.md` | claim autorizado, implementação, testes unitários e PR |
| `roles/qa.md` | validação ponta a ponta e evidências |
| `roles/reviewer.md` | revisão independente de código, arquitetura e segurança |
| `runtime.md` | modos de execução (local, padrão, e Docker Sandboxes), contrato do broker, credenciais e limites |
| `local-ports.md` | inventário das portas do host acessíveis a partir do sandbox |
| `guides/configuracao-ambiente.md` | instalação do modo Docker, OAuth, operação, receitas de ambiente e troubleshooting |
| `guides/medicao-e-instrumentos.md` | como uma medição falha: controles, sujeito, base, limites de ferramenta |
| `guides/jira.md` | adaptador do quadro para Jira |
| `guides/azure-devops.md` | adaptador do quadro para boards do Azure DevOps |
| `guides/qa-produto-modelo.md` | modelo do guia de QA por produto |
| `bootstrap.md` | prompt versionado usado na inicialização do coordenador |

## Como adotar em um projeto novo

1. **Copie esta pasta** para `.specs/agent-workflow/` na raiz do repositório e
   versione-a.
2. **Preencha `runtime.json`**: substitua todo `{{NOME}}` pelo valor do projeto
   (tabela abaixo). Comando que não se aplica recebe `"n/a"` e é declarado como
   não aplicável nos handoffs, nunca omitido. Ajuste `capacity` se precisar de
   teto menor.
3. **Escolha o adaptador do quadro**: use [`guides/jira.md`](guides/jira.md) ou
   [`guides/azure-devops.md`](guides/azure-devops.md) e preencha a tabela de
   boards em uso, quando houver. Para outra ferramenta (por exemplo GitHub
   Issues ou Linear), crie `guides/<ferramenta>.md` com as mesmas seções
   (Acesso, Equivalências, Status/Colunas, Claim, Branch/PR/registro,
   Evidência) e aponte `project.ticketTool.guide` para ele.
4. **Ignore o estado operacional**: acrescente `.agent-runtime/` ao
   `.gitignore` do repositório.
5. **Autenticação de QA**: se a aplicação tiver login, forneça um broker MCP que
   cumpra o [contrato do broker](runtime.md#contrato-do-broker-de-login) e um
   script de cadastro de contas; cadastre contas de automação com massa local.
   Sem autenticação, use `"n/a"` em `authBroker.serverName`.
6. **Guias de QA por produto**: copie
   [`guides/qa-produto-modelo.md`](guides/qa-produto-modelo.md) para cada
   produto com particularidades de ambiente e liste-os em
   `project.qaProductGuides`.
7. **Adaptadores de ferramenta**: crie `.claude/agents/*.md` (coordenador,
   desenvolvedor, QA, reviewer) com frontmatter executável apontando para
   `workflow.md` e para o papel correspondente; para Codex, faça o `AGENTS.md`
   da raiz direcionar a leitura destas specs e registre limites e adaptadores
   em `.codex/config.toml` e `.codex/agents/*.toml`.
8. **Modo Docker (opcional)**: forneça o script de ciclo de vida com os
   subcomandos de [runtime.md](runtime.md#comandos), preencha
   [`local-ports.md`](local-ports.md), `sandbox.localHostPorts`,
   `sandbox.networkAllowHosts` e `sandbox.productionHosts`.
9. **Valide a configuração**: `grep -n "{{" runtime.json` deve voltar vazio e
   `runtime.json` deve ser JSON válido. Os demais arquivos continuam citando
   `{{NOME}}` de propósito: são referências aos valores de `runtime.json`.
10. **Primeira sessão**: siga a [inicialização](#inicialização-recomendada).

## Placeholders e configuração

Todo `{{NOME}}` nestes arquivos é resolvido por `runtime.json`; o agente lê o
valor lá e nunca o supõe. Os exemplos são neutros e só ilustram o formato.

| Placeholder | Chave em `runtime.json` | O que é | Exemplo |
|---|---|---|---|
| `{{PROJECT_NAME}}` | `project.name` | nome do projeto | `Loja Exemplo` |
| `{{PROJECT_SLUG}}` | `project.slug` | identificador curto para nomes de sandbox e diretórios | `loja-exemplo` |
| `{{REPO_URL}}` | `project.repoUrl` | URL do repositório | `https://git.example.com/acme/loja` |
| `{{BASE_BRANCH}}` | `project.baseBranch` | branch base padrão dos PRs | `main`, `develop` |
| `{{BRANCH_PATTERN}}` | `project.branchPattern` | padrão de nome de branch com a key | `feature/<KEY>` |
| `{{LANGUAGES}}` | `project.languages` | linguagens do repositório | `TypeScript, Kotlin` |
| `{{FRAMEWORKS}}` | `project.frameworks` | frameworks principais | `React Native, Spring` |
| `{{PACKAGE_MANAGER}}` | `project.packageManager` | gerenciador de pacotes | `npm`, `gradle`, `poetry` |
| `{{INSTALL_COMMAND}}` | `project.commands.install` | instalar dependências na worktree | `npm ci` |
| `{{BUILD_COMMAND}}` | `project.commands.build` | build | `npm run build` |
| `{{TEST_COMMAND}}` | `project.commands.test` | suíte afetada ou completa | `npm test` |
| `{{TEST_SINGLE_COMMAND}}` | `project.commands.testSingle` | um arquivo/caso de teste (usado nas cinco repetições do §6) | `npm test -- <arquivo>` |
| `{{LINT_COMMAND}}` | `project.commands.lint` | lint | `npm run lint` |
| `{{TYPECHECK_COMMAND}}` | `project.commands.typecheck` | verificação de tipos ou compilação | `npx tsc --noEmit` |
| `{{E2E_COMMAND}}` | `project.commands.e2e` | testes ponta a ponta do QA | `npm run e2e` |
| `{{RUN_LOCAL_COMMAND}}` | `project.commands.runLocal` | subir a aplicação localmente | `docker compose up` |
| `{{DEPLOY_COMMAND}}` | `project.commands.deploy` | somente referência; **a esteira nunca executa** (§1.6) | `n/a` |
| `{{TICKET_TOOL}}` | `project.ticketTool.name` | ferramenta do quadro | `jira`, `azure-devops` |
| `{{TICKET_GUIDE}}` | `project.ticketTool.guide` | guia adaptador do quadro | `guides/jira.md` |
| `{{TICKET_WORKSPACE}}` | `project.ticketTool.workspace` | site ou organização do quadro | `acme` |
| `{{TICKET_PROJECT}}` | `project.ticketTool.project` | projeto(s) do quadro | `LOJA` |
| `{{CARD_KEY_PATTERN}}` | `project.ticketTool.keyPattern` | formato da key | `LOJA-<n>` |
| `{{SPEC_TOOL}}` | `project.specTool.name` | onde ficam as specs vinculadas | `Notion`, `Confluence`, `docs/` |
| `{{CODE_HOST}}` | `project.codeHost.name` | plataforma de código e PRs | `GitHub`, `GitLab` |
| `{{CODE_HOST_CLI}}` | `project.codeHost.cli` | CLI autenticado da plataforma | `gh`, `glab` |
| `{{QA_PRODUCT_GUIDES}}` | `project.qaProductGuides` | guias de QA por produto | `guides/qa-<produto>.md` |
| `{{AGENTS_SCRIPT}}` | `scripts.agents` | script de ciclo de vida do modo Docker | `./scripts/agents.sh` |
| `{{AUTH_ADMIN_SCRIPT}}` | `scripts.authAdmin` | script de cadastro de contas de automação | `./scripts/agent-auth.sh` |
| `{{PACKAGE_REGISTRY_HOSTS}}` | `sandbox.networkAllowHosts` | hosts liberados no sandbox (lista) | `registry.npmjs.org:443` |
| `{{PRODUCTION_HOSTS}}` | `sandbox.productionHosts` | hosts de produção bloqueados (lista) | `example.com`, `**.example.com` |
| `{{AUTH_BROKER_MCP}}` | `authBroker.serverName` | servidor MCP do broker de login | `app-auth` |
| `{{AUTH_PROFILES_TOOL}}` | `authBroker.tools.profiles` | ferramenta que lista perfis | `app_auth_profiles` |
| `{{AUTH_LOGIN_TOOL}}` | `authBroker.tools.login` | ferramenta que cria sessão efêmera | `app_auth_login` |
| `{{AUTH_DISPOSE_TOOL}}` | `authBroker.tools.dispose` | ferramenta que descarta sessão | `app_auth_dispose` |
| `{{UI_AUTOMATION_TOOL}}` | `qaRuntime.uiAutomationTool` | automação de UI/E2E do QA | `Playwright`, `Maestro`, `n/a` |
| `{{UI_AUTOMATION_VERSION}}` | `qaRuntime.uiAutomationVersion` | versão fixada da ferramenta | `1.50.0` |
| `{{UI_AUTOMATION_TARGET}}` | `qaRuntime.target` | navegador, emulador ou dispositivo | `chromium`, `android-emulator` |
| `{{TICKET_MCP_NAME}}`, `{{TICKET_MCP_URL}}` | `mcp.requiredRemoteServers[0]` | MCP remoto do quadro | `Jira`, URL do MCP remoto oferecido pela ferramenta |
| `{{SPEC_MCP_NAME}}`, `{{SPEC_MCP_URL}}` | `mcp.requiredRemoteServers[1]` | MCP remoto das specs | `Notion`, URL do MCP remoto oferecido pela ferramenta |
| `{{CODEX_MODEL_*}}` | `models.codex.*` | modelos por papel na engine Codex | modelo disponível na conta |

Preenchidos na inicialização da sessão (pelo script ou pela primeira mensagem
ao coordenador), a partir de `capacity` e do operador: `{{MAX_AGENTS}}`,
`{{DEV_WIP}}`, `{{QA_WIP}}`, `{{REVIEW_WIP}}` e `{{OPERATOR}}`. Dados por board
(colunas, campos, Tasks filhas) ficam na tabela "Boards em uso" do guia
adaptador, porque são tabelas da própria ferramenta.

## Adaptação por tipo de projeto

- **App mobile**: `qaRuntime` aponta para a ferramenta de automação de
  dispositivo e para o emulador; o artefato de sessão do broker é a sessão do
  app de teste. "Recarga" e "idade da sessão" do QA são reinício do app; a regra
  de estado da consulta na UI (§6) e o eixo de tela valem.
- **API backend sem interface**: o eixo de tela é não aplicável; o QA mede por
  chamadas à API, dados e efeitos (mensagens, arquivos, e-mails de teste), e
  os registros descrevem o resultado observável (resposta e efeito) em vez da
  tela. `uiAutomationTool` pode ser `"n/a"`; o broker devolve token para o
  cliente HTTP.
- **Monorepo**: um guia de QA por produto, portas inventariadas por grupo e
  duplicação conferida no repositório inteiro pelo reviewer.

## Registro operacional

O [§14 do workflow](workflow.md#14-registro-e-fonte-de-verdade) define o destino
e o formato de cada informação: **carimbos de QA/review no PR; evidência de
conclusão e observação útil no quadro; estado e tentativas em
`.agent-runtime/`.** O coordenador consolida a conclusão; não publica um
comentário por transição.

Use `.agent-runtime/<CARD>/<sha8>.md` no repositório principal, por caminho
absoluto, para o detalhe da execução. A pasta é ignorada pelo Git e não
atravessa worktrees. Provas necessárias aos gates também precisam de referência
preservada e acessível após o encerramento do ambiente, conforme o §14.

Não registre estado de sessão, histórico de cards ou incidentes no workflow.
Contexto para retomada pertence ao checkpoint operacional, não à spec.

## Pré-requisitos

- MCP do quadro (`{{TICKET_TOOL}}`) e da ferramenta de specs conectados à
  sessão, conforme o guia adaptador.
- MCP de navegador ou de dispositivo conectado para o QA, quando houver
  interface, e o broker de login, quando houver autenticação.
- Infraestrutura local do projeto disponível para o QA (por exemplo Docker) e
  `{{CODE_HOST_CLI}}` autenticado para o dev.
- Identidade do operador humano no quadro conhecida. O coordenador deve
  resolver ou perguntar uma vez; nunca deve adivinhar o responsável.
- Somente no modo Docker Sandboxes: `sbx` com gateway host-side `sbx mcp`;
  o `doctor` valida. Ver [modos de execução](runtime.md#modos-de-execução).
- Branch base e status válidos do projeto confirmados. A branch base normal é
  `{{BASE_BRANCH}}`, salvo regra explícita e confiável do card.

**Atenção aos limites de `tools` nos adaptadores:** `tools` é allowlist e
`disallowedTools` é denylist. O QA herda MCPs do gateway, mas bloqueia
`Write`, `Edit` e `Agent`; assim consegue receber ferramentas registradas
como o broker de login sem ganhar edição direta de código. Cada agente deve
falhar explicitamente se uma integração obrigatória não estiver disponível.

## Inicialização recomendada

O modo padrão é o **local**: a esteira roda no Claude Code aberto na raiz do
repositório, na máquina do operador, com os MCPs da própria sessão. Tudo o que
os agentes gravam (quadro, commits, PRs) sai na conta desse operador. O modo
**Docker Sandboxes** continua disponível como opção; ver
[modos de execução](runtime.md#modos-de-execução).

Os adaptadores em `.claude/agents/` são carregados ao iniciar a sessão. Depois
de criá-los ou alterá-los, reinicie o Claude Code.

### Modo local (padrão)

1. Abra o Claude Code na raiz do repositório e confira, com `/mcp`, o MCP do
   quadro, o da ferramenta de specs, o do navegador ou dispositivo e o broker
   de login. Na primeira vez em cada máquina, instale e registre o broker
   conforme [Broker de login no modo local](runtime.md#broker-de-login-no-modo-local).
2. Inicie a sessão do coordenador com as ferramentas de equipe habilitadas
   (`SendMessage`, `TaskCreate`, `ListAgents` só existem com a variável
   ligada, no mesmo terminal):

   ```sh
   export CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1      # PowerShell: $env:CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1"
   claude --agent coordenador --teammate-mode in-process
   ```

   Na primeira mensagem, peça que assuma o papel conforme `bootstrap.md` e
   informe os valores que o script preencheria: limite de agentes, WIP,
   operador humano, quadro, cards autorizados e branch base.

### Modo Docker Sandboxes (opcional)

```sh
{{AGENTS_SCRIPT}} doctor
{{AGENTS_SCRIPT}} setup
{{AUTH_ADMIN_SCRIPT}} set -Profile "<alias>" <URLs e descrição>
{{AGENTS_SCRIPT}} secrets
{{AGENTS_SCRIPT}} start -Operator "<identificador inequívoco do operador>"
# coordenador Codex
{{AGENTS_SCRIPT}} start -Engine codex -Operator "<identificador do operador>"
```

Para preparar uma máquina do zero nesse modo, siga
[`guides/configuracao-ambiente.md`](guides/configuracao-ambiente.md).

### Primeira mensagem

Nos dois modos, informe apenas o que não puder ser descoberto com segurança,
por exemplo:

```text
Opere a fila do quadro <projeto ou board>. O operador humano a receber os
cards é <identificador inequívoco>. Use <branch base> como base e limite o WIP
a 2 desenvolvimentos.
```

O coordenador mostra no terminal somente mudanças de estado, bloqueios,
decisões e o resumo final. Consulte `runtime.md` para cofre, login local,
modelos e limite de dez agentes. Contas e dados de teste são cadastrados por
alias no broker; seed genérico não é identidade válida.

## Observação sobre limites

As listas `tools` dos agentes removem ferramentas internas desnecessárias, mas
limites sobre quadro, specs, navegador e outros MCPs também dependem das
permissões configuradas nesses servidores. Este protocolo exige menor
privilégio; para bloqueio técnico absoluto, configure allowlists por servidor e
hooks de validação na instalação do Claude Code.

## Integração por ferramenta

- Claude Code: `.claude/agents/*.md` contém frontmatter executável e aponta para
  `workflow.md` e para o papel correspondente desta pasta.
- Codex: o `AGENTS.md` da raiz direciona a leitura destas specs quando a esteira
  multiagente for ativada; `.codex/config.toml` e `.codex/agents/*.toml`
  registram limite e adaptadores executáveis.
- Os arquivos `CLAUDE.md` e `AGENTS.md` continuam responsáveis pelas convenções
  gerais do repositório. Em conflito, vale a hierarquia de `workflow.md`.

As specs e os adaptadores Markdown devem ser versionados. Configurações locais,
credenciais, transcripts e `settings*.json` continuam fora do Git.

## Manutenção da documentação

O workflow descreve **como trabalhar**, não **o que aconteceu**. Regras gerais
ficam nele; responsabilidades específicas ficam nos papéis; receitas de ambiente
ficam nos guias; valores do projeto ficam em `runtime.json`; casos medidos,
conversas e pendências ficam nos registros de execução. Não promova um
incidente isolado a regra universal automaticamente.

Para uma alteração autorizada, siga o
[§20 do workflow](workflow.md#20-manutenção-deste-guia) e as regras de
[manutenção do coordenador](roles/coordinator.md#guardião-da-finalidade-do-workflow):
atualize a seção existente, remova formulações substituídas e confira referências.
Use condição, responsável, ação e critério verificável, com justificativa breve.
Não acrescente relatos de caso para justificar cada regra.

## Histórico fora da leitura obrigatória

Versões anteriores preservadas para consulta (por exemplo em `archive/`) não
são fonte normativa e não devem ser carregadas na inicialização ou nos
handoffs. O histórico das alterações pertence ao Git e aos registros
operacionais.
