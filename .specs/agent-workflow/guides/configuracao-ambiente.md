# Configuração do ambiente da esteira multiagente

Este guia prepara uma máquina Windows, macOS ou Linux para executar a esteira
com Docker Sandboxes. Ele cobre a instalação inicial, os logins, as identidades
de QA, o ciclo diário e as receitas de ambiente para medir. No modo local
(padrão), valem somente as seções 2, 8, 9 e 10 e o
[broker de login no modo local](../runtime.md#broker-de-login-no-modo-local).
As regras dos agentes continuam em `../workflow.md`; a referência técnica do
runtime está em `../runtime.md`. Os modos de falha de medição estão em
[`medicao-e-instrumentos.md`](medicao-e-instrumentos.md).

## 1. O que roda em cada camada

| Camada | Responsabilidade |
|---|---|
| Host | `sbx`, Git, runtime da stack (`{{LANGUAGES}}`), `{{CODE_HOST_CLI}}`, cofre de credenciais do sistema operacional e gateway MCP |
| Docker Sandbox | coordenador, subagentes, Docker privado e código montado |
| MCP remoto | quadro (`{{TICKET_TOOL}}`) e ferramenta de specs (`{{SPEC_TOOL}}`) |
| Worktrees | uma árvore por card, fora da árvore principal |

O sandbox da engine Codex se chama `{{PROJECT_SLUG}}-agents-codex`; o da engine
Claude, `{{PROJECT_SLUG}}-agents-claude`. Os dois são independentes. Configurar
uma engine não configura automaticamente a outra.

Clientes de uma mesma engine (app desktop, CLI, extensão) podem compartilhar
MCPs entre si. Esta esteira, porém, passa os MCPs por outro limite: o gateway do
Docker Sandboxes. Por isso, OAuth feito num cliente desktop não substitui o
OAuth feito com `sbx mcp auth`.

Referências públicas úteis: documentação de MCP de cada engine, documentação
do MCP remoto do quadro e da ferramenta de specs, e a página de troubleshooting
do Docker Sandboxes.

## 2. Pré-requisitos no host

Abra um terminal na raiz do repositório e confirme:

```sh
git --version
{{CODE_HOST_CLI}} --version
sbx version            # somente no modo Docker
```

Também são necessários:

- o runtime e o gerenciador de pacotes da stack (`{{PACKAGE_MANAGER}}`), nas
  versões fixadas pelo repositório;
- o interpretador exigido pelos scripts do projeto (`{{AGENTS_SCRIPT}}`,
  `{{AUTH_ADMIN_SCRIPT}}`), quando houver;
- Docker Desktop iniciado e Docker Sandboxes autenticado, no modo Docker;
- `{{CODE_HOST_CLI}}` autenticado;
- acesso humano ao quadro e à ferramenta de specs para concluir os
  consentimentos OAuth;
- ao menos uma conta de automação que exista na massa local usada pelo QA,
  quando a aplicação tiver autenticação;
- para apps mobile, o emulador ou dispositivo de teste e a ferramenta de
  automação definida em `qaRuntime`.

Autentique os CLIs quando necessário:

```sh
sbx login
{{CODE_HOST_CLI}} auth login
```

O executável da engine não precisa existir no `PATH` do host no modo Docker:
a engine usada pela esteira já está na imagem do Docker Sandbox.

## 3. Primeira configuração

Use a mesma engine em todos os comandos. Os exemplos abaixo usam Claude.

### 3.1 Diagnóstico inicial

```sh
{{AGENTS_SCRIPT}} doctor -Engine claude
```

Antes do `setup`, avisos de MCP ausente ou OAuth pendente são esperados. Falhas
em Git, runtime da stack, `sbx` ou no gateway MCP precisam ser corrigidas antes
de continuar.

### 3.2 Preparar sandbox e integrações

```sh
{{AGENTS_SCRIPT}} setup -Engine claude
```

O `setup` é idempotente e executa estas operações:

1. instala uma cópia confiável do broker `{{AUTH_BROKER_MCP}}` fora do
   repositório;
2. registra o broker e os MCPs de `mcp.requiredRemoteServers` no gateway;
3. cria o sandbox e a raiz de worktrees se ainda não existirem;
4. aplica ao sandbox as regras de bloqueio dos hosts de produção e as
   liberações explícitas necessárias (`sandbox.networkAllowHosts`).

A memória padrão é `auto`, deixando o `sbx` dimensionar a VM conforme o host.
Para escolher explicitamente, acrescente `-Memory 8g` ao `setup`. Isso vale
somente para a criação: um sandbox existente mantém sua memória atual.

O setup não grava senha de aplicação, não cria massa de teste e não inicia a
fila do quadro.

### 3.3 Cadastrar identidades de QA

Cadastre contas de automação revogáveis que já tenham os dados necessários no
ambiente local. Nunca cadastre conta humana ou usuário seed sem massa útil.

```sh
{{AUTH_ADMIN_SCRIPT}} set \
  -Profile "qa-<tenant>-slot1" \
  -Description "<tenant de teste>; <papel>; <massa coberta>" \
  -EntryUrl "http://localhost:<porta>/login" \
  -CredentialOrigin "http://localhost:<porta-do-provedor-de-identidade>" \
  -SuccessUrlPattern "http://localhost:<porta>/**" \
  -UsernameSelector '<seletor do campo de usuário>' \
  -ContinueSelector '<seletor do botão entre etapas, se houver>' \
  -PasswordSelector '<seletor do campo de senha>' \
  -LoginSelector '<seletor do botão que envia a senha>'
```

Substitua URLs, seletores e descrição pelos valores reais da aplicação local:

- `EntryUrl`: página em que o login inicia;
- `CredentialOrigin`: origem exata em que usuário e senha podem ser inseridos;
- `SuccessUrlPattern`: padrão de URL que prova que o login terminou;
- `UsernameSelector` e `PasswordSelector`: campos de credencial. Seletores devem
  apontar para o **campo** editável, não para um contêiner que compartilhe o
  mesmo atributo de teste;
- `ContinueSelector`: botão que avança entre etapas (por exemplo validação de
  SSO após o e-mail), em fluxos de duas etapas;
- `LoginSelector`: botão que envia a senha;
- `Profile`: alias sem usuário, e-mail, senha ou dado pessoal;
- `Description`: tenants, papéis e massa que a conta consegue testar.

Usuário e senha são solicitados de forma oculta e ficam no cofre do sistema
operacional do host; somente metadados ficam no índice do broker. O sistema
pode solicitar autorização de acesso ao cofre. Cofres não portáveis exigem
novo cadastro em cada máquina. Nenhum desses arquivos entra no repositório nem
no sandbox.

Confira os aliases sem revelar credenciais:

```sh
{{AUTH_ADMIN_SCRIPT}} list
{{AUTH_ADMIN_SCRIPT}} status
```

Para dois QAs simultâneos, mantenha dois aliases e massas independentes. Um
alias é um recurso exclusivo enquanto um cenário estiver em execução.

### 3.4 Autorizar os serviços

```sh
{{AGENTS_SCRIPT}} secrets -Engine claude
```

Esse comando:

- copia o token retornado por `{{CODE_HOST_CLI}}` para o cofre do sandbox sem
  colocá-lo na linha de comando;
- conclui o OAuth da conta usada pela engine, quando aplicável (Codex);
- abre os consentimentos OAuth do quadro e da ferramenta de specs no gateway.

Conclua os consentimentos no navegador. Autorize apenas os sites e workspaces
necessários. Na engine Claude, o login da assinatura é feito com `/login` na
primeira sessão, mas plataforma de código, quadro e specs continuam passando
pelo comando `secrets`.

### 3.5 Validar a instalação

```sh
{{AGENTS_SCRIPT}} doctor -Engine claude
```

O resultado saudável deve indicar gateway MCP disponível e cada MCP de
`mcp.requiredRemoteServers` registrado e autenticado. O estado do sandbox pode
ser `stopped`; isso é normal antes do primeiro `start`. Para conferir
diretamente o gateway, sem imprimir credenciais:

```sh
sbx mcp ls
sbx mcp auth status --all
```

## 4. Iniciar e encerrar

Inicie com o identificador inequívoco do operador humano no quadro:

```sh
{{AGENTS_SCRIPT}} start -Engine claude -Operator "<identificador do operador>"
```

Antes de abrir o coordenador, o script valida os OAuths. Os MCPs remotos e o
broker de login fazem parte do conjunto fixo definido por `--static-mcp` na
criação do sandbox e entram automaticamente quando `sbx run` abre o gateway da
sessão. Se um dos OAuths estiver indisponível, o `start` para sem reivindicar
cards.

Durante o uso e ao terminar o turno:

```sh
{{AGENTS_SCRIPT}} status -Engine claude
{{AGENTS_SCRIPT}} stop -Engine claude
```

`stop` preserva o sandbox, branches, worktrees, cofre de credenciais e tokens
duráveis. Ele remove somente sessões efêmeras de autenticação da aplicação.

## 5. Alterações e remoção

Depois de alterar o broker, `runtime.json` ou a lista de MCPs, reaplique a
configuração:

```sh
{{AGENTS_SCRIPT}} setup -Engine claude
{{AGENTS_SCRIPT}} doctor -Engine claude
```

Para visualizar os comandos sem alterar o ambiente, use `-DryRun`. Remoção do
sandbox é excepcional:

```sh
{{AGENTS_SCRIPT}} destroy -Engine claude -Force
```

`destroy` remove o sandbox selecionado e suas worktrees internas
(`sandbox.worktreesRoot`). Somente worktrees montadas a partir do host são
preservadas. Antes de usá-lo, confirme que branches foram publicadas e
evidências foram preservadas. Para reconstruir depois, repita `setup` e
`secrets`.

## 6. Diagnóstico rápido

| Sintoma | Verificação | Correção |
|---|---|---|
| `memory ... exceeds the maximum` ao criar a VM | conferir `sandbox.memory` e o limite informado na mensagem | usar `setup -Memory auto` ou um valor abaixo do limite, como `-Memory 8g`; não é preciso apagar o sandbox nem refazer login |
| `Unknown help topic mcp` | `sbx version` e `sbx mcp --help` | atualizar Docker Sandboxes |
| Docker autenticado, mas daemon não responde | `sbx diagnose` | `sbx daemon restart`, depois `doctor` |
| `MCP ... não registrado` | `sbx mcp ls` | executar `setup` |
| `OAuth pendente para MCP` | `sbx mcp auth status --all` | executar `secrets`, ou `sbx mcp auth <nome>` só para aquele MCP |
| Coordenador não encontra quadro/specs | confirmar as linhas saudáveis no `doctor` | executar `stop` e novo `start` |
| `409 Conflict: no MCP gateway is running` durante `mcp load` | script tenta carga dinâmica antes de existir uma sessão | não carregar MCP dinamicamente fora de `sbx run`; os MCPs estáticos entram com a sessão |
| Erro de `--static-mcp` ao reanexar | conferir se o script local está atualizado | não passar `--static-mcp` manualmente no `sbx run` |
| QA não encontra usuário ou massa | `{{AUTH_ADMIN_SCRIPT}} list` | cadastrar conta de automação compatível com a base local |
| Broker alterado, mas comportamento antigo continua | `setup` reinstala a cópia confiável; conferir o catálogo efetivo do gateway | ver a recuperação abaixo antes de interromper os agentes |
| Remote Control desconecta | `claude remote-control --verbose`; `401 Invalid bearer token` indica credencial expirada | renovar com `sbx exec {{PROJECT_SLUG}}-agents-claude claude auth login` e usar `/remote-control` novamente |
| Restauração de dependências não alcança o registro de pacotes | conferir o host do registro e `sandbox.networkAllowHosts` | aplicar `sbx policy allow network` ao vivo ou executar `setup` |
| QA recebe `403` em `host.docker.internal` | conferir se a porta consta em `sandbox.localHostPorts` | aplicar `localhost:<porta>` na política; o proxy faz a tradução |
| QA não encontra a ferramenta de automação ou o navegador de teste | conferir o cache da ferramenta dentro do sandbox | executar um novo `start`; o runtime instala de forma idempotente a versão de `qaRuntime` |
| Broker falha ao resolver credenciais | `sbx mcp inspect {{AUTH_BROKER_MCP}}` deve mostrar o interpretador fixado | executar `setup` e recadastrar a identidade usando o mesmo interpretador |

Não use `sbx reset`, `sbx rm --all`, `git reset --hard` ou remoção manual
recursiva de worktrees como troubleshooting.

### Broker registrado, mas ferramentas ausentes no gateway

Sintoma: `sbx mcp ls` mostra o broker pronto e `mcp load` retorna sucesso, mas a
listagem de ferramentas dentro do sandbox não inclui as ferramentas do broker.
O teste direto do broker no host não verifica essa conexão.

Recuperação sem reiniciar sandbox nem agentes: registrar a MESMA cópia
confiável sob um alias novo, preservando comando, argumentos e diretório de
trabalho, e carregá-la:

```sh
sbx mcp load <alias-novo> --sandbox {{PROJECT_SLUG}}-agents-claude
```

Os nomes das ferramentas não mudam com o alias do servidor. Só considere a
conexão recuperada depois de medir a listagem de ferramentas a partir de uma
conexão MCP iniciada DENTRO do sandbox e executar `{{AUTH_PROFILES_TOOL}}` pelo
gateway. Login no host, status `ready` e resposta `loaded` isoladamente não
comprovam acesso do agente. Essa verificação de catálogo também não comprova
que uma sessão de aplicação é reutilizável.

### Remote Control no sandbox Claude

O Remote Control requer uma versão recente do Claude Code, assinatura
Claude.ai e login interativo completo. Ele não funciona com chave de API, token
de `setup-token`, Bedrock, Vertex ou Foundry. Confira dentro da sessão com
`/status` e `/remote-control`. O transporte usa HTTPS de saída; não é necessário
publicar portas. Se ainda falhar, execute fora da sessão principal:

```sh
sbx exec -it {{PROJECT_SLUG}}-agents-claude bash
claude remote-control --verbose
```

Em plano Team ou Enterprise, um administrador também precisa habilitar Remote
Control nas configurações da organização.

## 7. Rede e serviços no sandbox

### Regra de ouro: serviço do HOST se alcança por `host.docker.internal`

Dentro do sandbox, `localhost` é o **próprio sandbox**, não a máquina do
operador. Todo serviço que roda no host — apps, APIs, bancos — se alcança por
`host.docker.internal:<porta>`, e a porta precisa estar liberada na política
(`localhost:<porta>`, ver [`local-ports.md`](../local-ports.md)). Confundir os
dois leva a "não está no ar" quando o serviço está de pé o tempo todo.

Quando a aplicação usa URLs ABSOLUTAS com `localhost` (por exemplo endereço de
API ou de módulo remoto em variável de build), trocar essas URLs para
`host.docker.internal` muda a ORIGEM, e o armazenamento do cliente escopado
por origem (onde costuma morar o token) deixa de valer. A saída é **espelhar a
MESMA porta** dentro do sandbox: escutar em `localhost:<porta>` e repassar para
`host.docker.internal:<porta>`, preservando a origem.

Regra derivada, para o QA: o que precisa provar o SHA (front, app, API do card)
é servido **de dentro**, a partir da worktree medida; dependências do host são
consumidas pelo espelho de porta.

### Protocolo não-HTTP atravessa o proxy por HTTP CONNECT

O proxy do sandbox só disca o destino depois de ver bytes HTTP; por isso um
relay TCP simples para um protocolo em que o servidor fala primeiro (MySQL,
PostgreSQL, MongoDB, Redis) parece morto: o servidor nunca envia o greeting. O
proxy aceita **HTTP CONNECT**, que abre túnel TCP puro. Receita, uma linha por
porta (o endereço do proxy está em `HTTP_PROXY`):

```sh
socat TCP-LISTEN:<porta>,fork,reuseaddr,bind=127.0.0.1 \
      PROXY:<host-do-proxy>:host.docker.internal:<porta>,proxyport=<porta-do-proxy>
```

O modo `PROXY:` do socat é o que emite o CONNECT; `TCP:` puro não serve. Como o
túnel escuta em `127.0.0.1:<porta original>`, a configuração versionada pode
ficar intocada. Diagnóstico do túnel: conectar e esperar bytes. Greeting =
funciona; zero bytes = o túnel não é CONNECT, é relay simples.

### Como distinguir porta bloqueada de porta sem serviço

TCP cru NÃO distingue: o proxy aceita a conexão antes de discar o destino, então
porta viva e porta morta parecem iguais. O sinal está na resposta do proxy a um
`curl http://host.docker.internal:<porta>/`:

| Resposta | Significado |
|---|---|
| `403 Blocked by network policy` | política bloqueando — falta `sbx policy allow network` |
| `500 dial tcp ... refused` | política OK, **nada escutando** (ou serviço só em IPv4 enquanto o proxy disca IPv6) |
| `500 malformed HTTP response "..."` | política OK e **serviço vivo** falando outro protocolo (por exemplo handshake de banco) |
| `500 EOF` | política OK e serviço vivo que fecha ao receber HTTP |

Use uma porta sabidamente fora da política como controle negativo: ela tem de
devolver `403`.

### Túneis compartilhados

Túneis de infraestrutura costumam ficar de pé para todos os agentes, nas portas
originais. Duas coisas confundem quem mede:

1. **Vários PIDs na mesma porta é normal** num túnel com `fork`: o processo pai
   e os filhos por conexão aparecem com a mesma linha de comando. Não os mate
   por parecerem duplicados.
2. **`Address already in use` ao subir o seu túnel quase sempre significa que
   ele já existe.** Use o existente; não procure dono nem derrube. Recriar um
   túnel caído **na mesma porta** é restauração; recriar em porta diferente
   quebra silenciosamente quem esperava a original.

O executável real de uma ferramenta pode não ter o nome do comando (pacotes
podem instalar o binário com sufixo de versão). Detector por nome exato de
executável devolve zero com dezenas de processos vivos: case por substring e
confirme com um controle que liste o universo de executáveis.

## 8. Subir serviços do projeto para medir

- **Worktree de agente no disco interno**, criada com `git worktree add --lock`
  (as destravadas podem ser podadas no meio do trabalho). No modo Docker, o
  mount do host não é lugar de instalar dependências nem de medir: dependências
  instaladas pelo sistema operacional do host podem trazer binários de outra
  plataforma, e gerenciadores de pacotes baseados em links simbólicos ou
  hardlinks podem ter os links degradados em cópias, quebrando a resolução de
  módulos — a suíte fica toda vermelha, parecendo defeito do código. O
  checkout principal também não é lugar de medir: meça na worktree do card.
- **Nunca editar configuração versionada** nem qualquer arquivo da worktree
  medida — árvore suja invalida a proveniência do SHA. Sobrescreva por variável
  de ambiente ou linha de comando. Ao terminar, `git status --porcelain`
  continua vazio.
- **Trate endereços e connection strings ANTES de subir a aplicação.** Com o
  destino errado a aplicação costuma subir normalmente, e a falha só aparece
  quando a tela pede dado — aí quem mede persegue hipótese sobre o card, e o
  defeito é de ambiente. Antes de sobrescrever um endereço, confira como a
  aplicação o consome: há clientes que derivam outra propriedade (região,
  protocolo, tenant) do host da URL, e o override errado derruba o serviço.
- **Connection string é credencial**: afirme o destino ("aponta para o banco
  local, porta X"), nunca o conteúdo. Arquivo temporário com segredo fica com
  permissão restrita ao usuário, fora do repositório, nunca é impresso e é
  apagado com sobrescrita ao fim.
- **Provar por CONTEÚDO que subiu o serviço certo**: um campo de identificação
  (título do documento de API, `<title>` do HTML, versão exposta) e a
  existência das rotas que o card consome. Porta aberta não identifica
  produto. Controle negativo de rota: sem credencial, a rota real devolve 401 e
  uma rota inexistente devolve 404; se os dois derem o mesmo código, o status
  não discrimina e a conclusão não vale.
- **Workers e consumidores**: antes de subir um worker num ambiente
  compartilhado, confirme que as rotinas agendadas estão desligadas no perfil
  de desenvolvimento; senão subir o worker solta um job na massa de outro
  agente. Prove por conteúdo do log que ele consome a fila esperada. A
  propagação assíncrona (escrita → barramento → modelo de leitura) tem latência
  que varia com o estado do consumidor: aqueça antes de cronometrar e não
  conclua ausência a partir da primeira tentativa.
- **Artefatos que a aplicação cria na árvore** em tempo de execução (diretórios
  de log com caminho de outro sistema operacional, caches) sujam o
  `git status` e podem quebrar builds seguintes; remova no teardown e declare.
- **SDKs e ferramentas**: instale a versão fixada pelo repositório (arquivo de
  versão do SDK, `engines`, lockfile), não a mais recente; versão errada de
  ferramenta de automação contra um binário de navegador ou emulador em cache
  falha parecendo ambiente quebrado.
- **Custo de disco por worktree**: instale dependências na worktree com o
  comando do projeto (`{{INSTALL_COMMAND}}`); com gerenciador de pacotes de
  store compartilhada, passe o store explicitamente na linha de comando quando a
  variável de ambiente não for honrada, e instale só o escopo que a medição
  usa. Artefatos de build costumam ser a maior parcela do custo; papel que só lê
  e roda arquivo único pode usar worktree esparsa.

## 9. Disco

- Worktree de card em `PR_READY` sai assim que o dono encerra; worktree de
  ciclo superado (SHA antigo, carimbo caduco) sai junto com o carimbo novo. O
  commit continua alcançável no repositório principal.
- Ninguém remove worktree alheia. Quem precisa de espaço pede ao coordenador,
  que aplica as condições de [remoção de worktrees](../roles/coordinator.md#remoção-de-worktrees-e-liberação-de-disco).
- Primeiro alívio: artefatos de build e dependências instaladas das próprias
  worktrees encerradas — são recriáveis e não versionados.
- Ciclo novo do mesmo card: **mova** a worktree preservada com
  `git checkout --detach <sha-novo>` em vez de criar outra, e prove a
  proveniência por conteúdo (símbolo que só existe no SHA novo).
- Com dependências em hardlink para um store, `du` promete mais alívio do que
  `df` entrega; para arquivos reais (artefatos de build), os dois batem. Ver
  [medição](medicao-e-instrumentos.md#5-limites-da-ferramenta).

## 10. Git no ambiente

- Hook do repositório que falha por ferramenta ausente no ambiente segue a
  regra do [desenvolvedor](../roles/developer.md#handoff-correções-e-pr).
- **`git checkout -- <arquivo>` para reverter uma mutação pode APAGAR a
  correção.** Numa worktree de correção o HEAD é o SHA REPROVADO: o comando
  traz o arquivo de volta ao **defeito**, levando junto o conserto ainda não
  commitado. Para falsificação em worktree cujo HEAD não é o código testado,
  guarde backup fora da worktree, restaure de lá e confira arquivo a arquivo
  depois de cada rodada.
- Worktrees de QA e review são destacadas por desenho: `@{u}` não resolve
  nelas. Publicação se confere por identidade com `origin/<branch>`, conforme o
  §5 do workflow.
- A base se resolve no remoto e se mede pelo SHA; ver
  [medição](medicao-e-instrumentos.md#3-grandezas-bases-e-comparações).

## 11. Arquivos de configuração

| Arquivo | Conteúdo |
|---|---|
| `../runtime.json` | projeto, comandos, engine padrão, modelos, capacidade, MCPs e bloqueios de rede |
| `../runtime.md` | arquitetura, contrato do broker e comportamento técnico do runtime |
| `../bootstrap.md` | instrução inicial entregue ao coordenador |
| `../local-ports.md` | inventário de portas do host liberadas ao sandbox |
| `{{AGENTS_SCRIPT}}` | comandos públicos do ciclo de vida (fornecido pelo projeto) |
| `{{AUTH_ADMIN_SCRIPT}}` | administração do cofre de identidades do QA (fornecido pelo projeto) |

Segredos, tokens, cookies, sessões e artefatos de sessão nunca devem ser
documentados, versionados, anexados ao quadro ou copiados para prompts.
