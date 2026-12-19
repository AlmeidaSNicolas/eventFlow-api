# Runtime local da esteira

Este arquivo descreve o comportamento técnico do runtime depois de configurado.
Para instalação do zero do modo Docker, OAuth, checklist de validação e
troubleshooting, veja
[`guides/configuracao-ambiente.md`](guides/configuracao-ambiente.md).
Todos os valores citados como `{{NOME}}` vêm de [`runtime.json`](runtime.json).

## Modos de execução

| Modo | Onde os agentes rodam | Quando usar |
|---|---|---|
| **Local (padrão)** | Claude Code (ou Codex) na máquina do operador, na raiz do repositório | operação normal |
| Docker Sandboxes (opcional) | uma VM `sbx` por engine, com gateway MCP host-side | quando for preciso isolar a equipe do host |

### Modo local

- Os agentes usam os MCPs da sessão do operador: o do quadro
  (`{{TICKET_MCP_NAME}}`), o da ferramenta de specs (`{{SPEC_MCP_NAME}}`), o do
  navegador ou dispositivo usado pelo QA e o broker de login
  (`{{AUTH_BROKER_MCP}}`). Toda escrita sai na conta desse operador.
- Não há gateway nem `host.docker.internal`: serviços, APIs, bancos e
  navegador são alcançados por `localhost`. Endereços específicos de sandbox
  devolvidos pelo broker não se aplicam; use os endereços host-side.
- Worktrees ficam fora da árvore principal, em diretório irmão do repositório
  (por exemplo `../{{PROJECT_SLUG}}-worktrees`). `worktreesRoot` em
  `runtime.json` vale só para o modo Docker.
- Capacidade, WIP e modelos continuam os de `runtime.json`; o operador os
  informa ao coordenador na primeira mensagem, no lugar do script.
- As seções sobre sandbox, gateway, política de rede e `sbx` valem somente
  para o modo Docker.

### Broker de login no modo local

O broker é um servidor MCP do projeto (`{{AUTH_BROKER_MCP}}`) que cumpre o
[contrato do broker](#contrato-do-broker-de-login). No modo local ele é
instalado e registrado à mão, com os mesmos passos que o script do modo Docker
(`{{AGENTS_SCRIPT}}` `setup`) executaria, trocando o registro no gateway por
`claude mcp add`:

1. **Cópia confiável fora do repositório.** Copie o servidor do broker e seus
   auxiliares para um diretório do usuário fora do worktree e instale ali as
   dependências fixadas. O código com acesso ao cofre não roda a partir de uma
   árvore que agentes podem editar.
2. **Registro no Claude Code**, com escopo `local` (só esta máquina e este
   projeto, fora do repositório):

   ```sh
   claude mcp add {{AUTH_BROKER_MCP}} -s local -- <comando do broker> <argumentos>
   claude mcp get {{AUTH_BROKER_MCP}}   # deve mostrar Connected
   ```

   Fixe nos argumentos o executável exato do interpretador que gravou o cofre,
   quando o cofre depender do interpretador (por exemplo um cofre cifrado por
   usuário e por runtime).
3. **Conta de automação**: cadastre com `{{AUTH_ADMIN_SCRIPT}}`, conforme
   [Cadastro de contas de automação](#cadastro-de-contas-de-automação), e
   confira com a listagem de perfis.
4. **Reinicie o Claude Code.** MCPs e adaptadores só carregam ao abrir a
   sessão.
5. **Valide antes da esteira**, chamando as ferramentas na sessão:
   `{{AUTH_PROFILES_TOOL}}`; `{{AUTH_LOGIN_TOOL}}` com um perfil e o alvo local
   no ar; e `{{AUTH_DISPOSE_TOOL}}` em cada sessão criada. Aqueça o alvo antes:
   a primeira carga depois de instalar dependências pode exceder o tempo de
   login.

Diferenças em relação ao modo Docker:

- No modo local, as ferramentas de MCP podem chegar adiadas e só ficam
  disponíveis depois de uma busca. Por isso o adaptador do coordenador lista
  `ToolSearch`, `mcp__{{AUTH_BROKER_MCP}}` e o MCP do navegador ou dispositivo
  em `tools`.
- As sessões ficam em `.agent-runtime/auth/` do repositório principal, que
  precisa estar no `.gitignore`.
- Se o broker completar um handshake contra uma porta fixa do alvo, faça lock
  dela; não pode haver outro serviço rodando nessa porta.
- Depois de alterar o broker versionado, repita os passos 1 e 4.

## Contrato do broker de login

Projetos sem autenticação na aplicação não precisam de broker; declare isso em
`runtime.json` (`authBroker.serverName: "n/a"`) e o QA registra o eixo como não
aplicável. Quando houver autenticação, o broker do projeto cumpre:

- `{{AUTH_PROFILES_TOOL}}` lista aliases e descrições, nunca credenciais;
- `{{AUTH_LOGIN_TOOL}}(profile)` faz **uma** tentativa determinística na
  origem autorizada e devolve somente o caminho de um artefato de sessão
  efêmera em `.agent-runtime/auth/<sessão>` (por exemplo `storageState` de
  automação web, token para cliente HTTP ou sessão de dispositivo), com TTL
  padrão de `authBroker.sessionTtlMinutes`;
- `{{AUTH_DISPOSE_TOOL}}(session)` descarta a sessão;
- credenciais nunca são passadas ao modelo, ao sandbox, a argumentos de
  processo ou a mensagens de erro; falha relata apenas a classe (seletor,
  passo, timeout, origem recusada);
- redirecionamento para origem diferente da cadastrada é recusado;
- MFA só é resolvido automaticamente por mecanismos locais e de loopback do
  ambiente de desenvolvimento; nunca contra e-mail ou infraestrutura remotos.
  MFA interativo fora desse contrato, perfil ausente ou conta sem dados na
  massa atual resulta em `BLOCKED_TEST_IDENTITY`.

## Arquitetura do modo Docker

O bootstrap cria **um Docker Sandbox por engine** (`claude` ou `codex`). Dentro
dele, o coordenador cria os subagentes sob demanda. O sandbox isola a equipe do
host; os cards são isolados entre si por worktrees, branches, Compose projects,
portas, bancos/massas e usuários de QA.

Topologia padrão:

| Papel | WIP | Observação |
|---|---:|---|
| Coordenador | 1 | agente principal e único interlocutor regular |
| Desenvolvedor | 3 | um card por dev |
| QA | 2 | uma validação por QA |
| Reviewer | 2 | uma revisão por reviewer |

São oito agentes na ocupação normal. O teto é dez, incluindo o coordenador; os
dois slots livres existem para reposição ou correção urgente, não para novos
papéis. O coordenador não cria analista de spec nem especialista de segurança
sem designação do operador.

## Comandos

O modo Docker exige que o projeto forneça um script de ciclo de vida
(`{{AGENTS_SCRIPT}}`) com os subcomandos abaixo. A partir da raiz:

```sh
{{AGENTS_SCRIPT}} doctor
{{AGENTS_SCRIPT}} setup
{{AGENTS_SCRIPT}} secrets
{{AGENTS_SCRIPT}} start -Operator "<identificador do operador no quadro>"

# alternativa: coordenador Codex
{{AGENTS_SCRIPT}} start -Engine codex -Operator "<identificador do operador>"

{{AGENTS_SCRIPT}} status
{{AGENTS_SCRIPT}} stop

# remove somente a VM da engine escolhida; nunca remove worktrees do host
{{AGENTS_SCRIPT}} destroy -Force
```

| Subcomando | Responsabilidade mínima |
|---|---|
| `doctor` | verificar pré-requisitos, gateway MCP, MCPs registrados e OAuth, sem imprimir credenciais |
| `setup` | idempotente: instalar a cópia confiável do broker, registrar MCPs no gateway, criar sandbox e raiz de worktrees, aplicar política de rede e bloqueio de produção |
| `secrets` | registrar credenciais duráveis no cofre do sandbox por pipe, nunca por argumento; abrir os fluxos OAuth |
| `start` | validar OAuth, preencher `bootstrap.md` com os valores de `runtime.json` e abrir o coordenador; parar sem reivindicar cards se algo faltar |
| `status`, `stop` | consultar e encerrar de forma reversível, removendo só sessões efêmeras de `.agent-runtime/auth` |
| `destroy -Force` | remover o sandbox e seu estado interno; nunca `sbx rm --all`, `reset` ou remoção recursiva de worktrees do host |

`stop` é a operação normal e reversível. `destroy -Force` remove o sandbox e
seu estado interno, incluindo as worktrees em `sandbox.worktreesRoot`; use
apenas depois que branches estiverem publicadas e as evidências tiverem sido
preservadas. O cofre de credenciais do host permanece intacto.

Para conferir comandos sem executá-los, o script aceita `-DryRun`.

### Memória do sandbox

`sandbox.memory` em `runtime.json` usa `"auto"` por padrão. Nesse modo, o
script não envia `--memory` ao `sbx create`, e o Docker Sandboxes dimensiona
a VM conforme o host; consulte `sbx create --help` para a versão instalada.

O parâmetro `-Memory` tem precedência sobre `sandbox.memory` somente naquela
execução:

```sh
# Deixar o sbx escolher a memória, mesmo se runtime.json tiver valor fixo
{{AGENTS_SCRIPT}} setup -Engine claude -Memory auto

# Reservar explicitamente 8 GiB para uma nova VM
{{AGENTS_SCRIPT}} setup -Engine claude -Memory 8g

# Conferir o comando de criação sem executar o setup
{{AGENTS_SCRIPT}} setup -Engine claude -Memory 8g -DryRun
```

Valores explícitos, como `8g` ou `8192m`, são enviados ao `sbx`, que valida os
limites da máquina. O script não reduz silenciosamente um valor explícito
recusado. O `doctor` mostra a configuração para novas VMs, não a memória
efetivamente alocada a uma VM existente.

A memória é aplicada na criação. Se o sandbox já existir, `setup`, `secrets`
e `start` preservam a alocação atual, inclusive quando recebem `-Memory`.
Alterar `runtime.json` também não redimensiona VMs existentes. O erro de
memória acima do limite do host está no
[guia de diagnóstico](guides/configuracao-ambiente.md#6-diagnóstico-rápido).

## Credenciais

- Plataforma de código (`{{CODE_HOST}}`): `secrets` lê o token do CLI
  autenticado (`{{CODE_HOST_CLI}}`) por pipe e registra o segredo somente no
  sandbox da engine escolhida. O valor não entra em argumento do comando.
- Codex: `secrets -Engine codex` inicia o OAuth da conta da engine
  (`sbx secret set -g openai --oauth`).
- Claude por assinatura: no primeiro `start`, executar `/login` dentro da
  sessão quando solicitado; não há chave de API no repositório.
- Quadro, ferramenta de specs e navegador: fornecidos pelo MCP Gateway
  configurado no host. `setup` registra os MCPs remotos de
  `mcp.requiredRemoteServers`; `secrets` abre seus fluxos OAuth; e a criação do
  sandbox fixa esses servidores com `--static-mcp`. O gateway nasce junto com
  a sessão aberta por `sbx run`; uma simples execução via `sbx exec` não cria
  gateway e, portanto, não deve ser seguida por `sbx mcp load`. OAuth feito em
  outro cliente (por exemplo um app desktop) não é reutilizado
  automaticamente pelo Docker Sandboxes.
- Aplicação sob teste: fornecida exclusivamente pelo broker host-side
  `{{AUTH_BROKER_MCP}}`. O QA enxerga aliases e sessões, não credenciais.

### Cadastro de contas de automação

O perfil precisa apontar para uma conta **de automação, revogável e já presente
na massa local que será medida**. Não use conta humana nem seed genérico. A
descrição deve dizer quais tenants, perfis e cenários aquela conta cobre.

Cadastre uma vez no host, com o script de administração do projeto:

```sh
{{AUTH_ADMIN_SCRIPT}} set \
  -Profile "qa-<tenant>-slot1" \
  -Description "<tenant de teste>; <papel>; <massa coberta>" \
  -EntryUrl "http://localhost:<porta>/login" \
  -CredentialOrigin "http://localhost:<porta-do-provedor-de-identidade>" \
  -SuccessUrlPattern "http://localhost:<porta>/**"
```

Usuário e senha são solicitados de forma oculta e ficam no cofre do sistema
operacional do host (por exemplo cofre cifrado por usuário no Windows ou
Keychain no macOS); somente metadados e a referência ao item ficam no índice
do broker, fora do repositório. Cada atualização cria um item novo antes de
substituir o índice, preservando a associação entre credencial e URLs se a
gravação falhar. O sandbox não recebe esses arquivos nem as senhas. Cofres
não portáveis exigem novo cadastro em cada máquina.

`EntryUrl` é onde o login começa. `CredentialOrigin` é a origem EXATA na qual
o broker aceita preencher os campos; redirecionamento para outra origem é
recusado. `SuccessUrlPattern` prova que o fluxo terminou. Como as portas são
fixadas no perfil, mantenha um perfil por slot/capacidade quando dois QAs
executarem em paralelo. Em apps mobile ou APIs sem tela de login, o perfil
descreve o equivalente (endpoint de token, app e dispositivo de teste), com as
mesmas garantias.

Essas URLs pertencem ao broker host-side e continuam usando `localhost`. No
modo Docker, o broker também devolve os endereços equivalentes vistos de
dentro do sandbox (com `host.docker.internal`). Não grave credenciais
duplicadas só para trocar o hostname.

```sh
{{AUTH_ADMIN_SCRIPT}} list
{{AUTH_ADMIN_SCRIPT}} status
{{AUTH_ADMIN_SCRIPT}} remove -Profile "qa-<tenant>-slot1" -Force
```

O QA chama `{{AUTH_PROFILES_TOOL}}`, depois `{{AUTH_LOGIN_TOOL}}(profile)`. O
resultado contém apenas `.agent-runtime/auth/<sessão>`, com TTL padrão de
`authBroker.sessionTtlMinutes`. O QA usa esse artefato na ferramenta de
automação (`{{UI_AUTOMATION_TOOL}}`) ou no cliente HTTP e chama
`{{AUTH_DISPOSE_TOOL}}` ao terminar.

Cookies, tokens e artefatos de sessão nunca são lidos pelo agente,
versionados ou anexados ao quadro.

O registro do broker fixa o mesmo executável de interpretador que executou o
`setup`, quando o cofre depender dele. Execute `setup`, `secrets` e o cadastro
de identidades no mesmo interpretador.

### Sessão compartilhada entre QAs

O padrão é uma sessão por QA, descartada ao fim do teste. O coordenador pode
autorizar **uma** sessão compartilhada pela esteira para reduzir passagens
pelo passo da senha. Nesse caso:

1. o coordenador designa **um** QA para autenticar; os demais não chamam o
   broker;
2. esse QA faz **uma** tentativa; se falhar, para e relata apenas a classe do
   erro, nunca a mensagem;
3. o QA reporta ao coordenador o caminho da sessão, a origem que carrega o
   token corrente, o tenant e a hora da gravação; o coordenador distribui;
4. os demais usam o artefato sem copiá-lo para outro lugar;
5. o descarte é do coordenador, ao fim do trabalho: quem cria a sessão não é
   dono dela e não sabe quem continua em campo;
6. sessão compartilhada **não** dispensa a serialização do eixo de tela
   (§12 do workflow), e trocar o tenant da sessão exige anúncio prévio
   (ver [medição](guides/medicao-e-instrumentos.md#7-sessões-tenants-e-dados-de-teste)).

Se o erro de uma tentativa de login puder conter a credencial (por exemplo o
valor de um campo preenchido aparecendo na mensagem), não repita o passo da
senha até o broker redigir esse argumento. Credencial que apareceu num retorno
de ferramenta é credencial exposta: rotacione.

### Requisito do gateway

O broker é registrado por `setup` como processo MCP stdio no host e exposto
ao sandbox em modo estático. Antes do registro, o script copia o servidor e os
auxiliares do cofre para um diretório do usuário fora do repositório e
instala ali as dependências fixadas. O gateway executa essa cópia fora do
worktree. Depois de atualizar o broker versionado, rode `setup` novamente para
reinstalar a cópia.

Isso requer uma versão do Docker Sandboxes que ofereça `sbx mcp`. `doctor`
detecta a capacidade e recusa um fallback inseguro. Se `doctor` mostrar uma
versão sem esse subcomando, atualize o Docker Sandboxes antes do primeiro
`setup`.

## Bloqueio de produção

O runtime e os papéis proíbem produção. Como defesa técnica adicional,
`sandbox.productionHosts` em `runtime.json` lista os domínios de produção do
projeto (`{{PRODUCTION_HOSTS}}`), inclusive subdomínios por curinga
(`**.<domínio>`). No `setup`, o script cria regras `deny` limitadas ao
sandbox. Não use URLs, tokens ou credenciais completas nesse campo, somente
hostnames.

Se surgir outro domínio de produção, inclua-o nessa lista antes de iniciar a
esteira. Esse bloqueio não impede o quadro, a ferramenta de specs, a
plataforma de código nem os serviços locais.

### Registros de pacotes e downloads da stack

Gerenciadores de pacotes, restauração de dependências e downloads de
navegadores ou SDKs de teste costumam consultar vários subdomínios do mesmo
serviço. Liste em `sandbox.networkAllowHosts` (`{{PACKAGE_REGISTRY_HOSTS}}`)
somente os hosts e portas TLS necessários à stack, com curinga restrito ao
domínio do serviço (por exemplo `**.<registro>:443`). O `setup` aplica a lista
aos sandboxes. Ela não libera outros domínios nem tráfego sem TLS.

Com agentes em execução, a regra pode ser aplicada ao vivo, sem `stop`:

```sh
sbx policy allow network --sandbox {{PROJECT_SLUG}}-agents-claude "<host>:443"
sbx policy allow network --sandbox {{PROJECT_SLUG}}-agents-codex "<host>:443"
```

### Remote Control do Claude

O Remote Control mantém o processo no sandbox e usa somente conexões HTTPS de
saída. `api.anthropic.com:443`, exigido oficialmente, e
`a-api.anthropic.com:443`, usado pelo transporte da sessão autenticada, estão
declarados em `sandbox.networkAllowHostsByEngine.claude` no `runtime.json` e são
liberados pelo `setup` somente no sandbox Claude. Não use wildcard amplo para
contornar falha de transporte.

Depois de alterar essa lista, reaplique e reconecte:

```sh
{{AGENTS_SCRIPT}} setup -Engine claude
# dentro da sessão Claude
/remote-control
```

Remote Control exige login Claude.ai por `/login`; API key, token criado por
`setup-token`, Bedrock, Vertex e Foundry não atendem esse recurso. Para
diagnóstico detalhado, inicie uma sessão separada com
`claude remote-control --verbose`.

Se o diagnóstico chegar a registrar o ambiente, mas retornar `401 Invalid
bearer token`, renove o login dentro do sandbox em execução. Isso não exige
parar os agentes nem reiniciar o sandbox:

```sh
sbx exec {{PROJECT_SLUG}}-agents-claude claude auth login
```

## Portas e Docker

O sandbox possui um Docker daemon privado compartilhado pela equipe. Cada slot
de QA deve reservar um bloco de portas e um `COMPOSE_PROJECT_NAME` derivado da
key, por exemplo `<key-em-minúsculas>-qa1`. O coordenador serializa operações
que disputem um mesmo banco, volume ou porta. Navegador do host é
complementar; o portão normal usa a automação headless definida em
`qaRuntime` dentro do sandbox. Quando o alvo de QA não puder rodar dentro do
sandbox (por exemplo emulador mobile que exige virtualização do host), o eixo
de tela roda no modo local, e o carimbo declara onde a medição foi feita.

Há duas topologias distintas:

- serviço iniciado pelo agente dentro do sandbox: `http://localhost:<porta>`;
- serviço já executado no host: `http://host.docker.internal:<porta>`.

O proxy traduz `host.docker.internal` para `localhost` antes de avaliar a
política. Por isso `sandbox.localHostPorts` vira regras `localhost:<porta>`;
não use `host.docker.internal:<porta>` na política. O `start` também garante a
ferramenta de automação definida em `qaRuntime`, de forma idempotente. As
dependências e os binários de teste ficam persistidos na VM até um `destroy`.

O inventário completo, as fontes consultadas e as exclusões deliberadas ficam
em [`local-ports.md`](local-ports.md). Uma nova porta externa deve ser incluída
nesse inventário e em `runtime.json` no mesmo commit.
