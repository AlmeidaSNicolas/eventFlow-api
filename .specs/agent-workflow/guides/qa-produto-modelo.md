# Guia de QA — modelo por produto

Modelo para o complemento do papel [`roles/qa.md`](../roles/qa.md) de cada
produto do projeto. Copie este arquivo para `guides/qa-<produto>.md`, preencha
as seções com o que for **medido** na stack daquele produto e liste o caminho em
`{{QA_PRODUCT_GUIDES}}` (`runtime.json`). As regras gerais abaixo valem para
qualquer produto e permanecem na cópia; o que for específico entra no lugar dos
marcadores `<...>`.

O guia do produto é lido no **início** da validação, antes do primeiro
carimbo, mesmo que o primeiro eixo não o use.

## Ambiente e portas

- Serviços e portas do produto: `<serviço → porta → origem da configuração>`.
  Registre também qual serviço carrega qual outro (por exemplo host que carrega
  módulos remotos, app que consome API, worker que consome fila).
- **O que o host carrega vem da configuração, não da sua porta.** Worktree nova
  não herda arquivos locais ignorados (por exemplo `.env.local`); suba os
  serviços com as URLs de dependências explícitas no ambiente do processo, ou
  reaponte a porta para a árvore em medição e prove por conteúdo.
- Sessão do cliente é por **origem** (esquema + host + porta) na web e por
  instalação no mobile: alvo em porta ou build novo pode cair no login.
- Serviços: subir da árvore em medição com o comando do projeto
  (`{{RUN_LOCAL_COMMAND}}`) e a porta explícita na linha de comando ou no
  ambiente (que vence perfis de execução); porta própria anunciada. Registre dependências cuja ausência degrada o comportamento sem
  ser regressão do card (`<dependência → sintoma esperado quando fora>`).
- Antes de qualquer leitura: prova do que montou (`<mecanismo do framework que
  aponta o arquivo-fonte do componente montado>`), idade da sessão de UI
  (recarga obrigatória) e, quando o card envolver persistência local no
  cliente, o estado dessa persistência (que pode ser VARIÁVEL do experimento,
  não ambiente).

## Autenticação e massa

- **QA não digita senha nem reaproveita sessão humana.** Obter o artefato de
  sessão pela ferramenta `{{AUTH_LOGIN_TOOL}}`, usando um alias previamente
  listado por `{{AUTH_PROFILES_TOOL}}`. O broker faz uma única tentativa
  determinística na origem autorizada; tentativa e erro no endpoint, token
  copiado de navegador e usuário compartilhado são proibidos.
- O perfil precisa apontar para uma conta de automação existente na massa que
  está sendo medida. Ausência de dados/permissões ou MFA interativo gera
  `BLOCKED_TEST_IDENTITY`, não pedido de senha ao operador.
- Fluxo de login do produto, quando atravessar aplicações: `<origem do login →
  handshake → origem que recebe o token>`.
- Escrita em massa é reservada e ANUNCIADA antes (banco local de teste, tenant
  de teste); registrar o tocado e reverter quando couber. Consulta direta ao
  banco SEMPRE filtra pelo tenant em medição (`<coluna/chave de tenant>`).
- Modelos de leitura, projeções e caches do produto: `<fonte de escrita →
  mecanismo de propagação → fonte de leitura>`. Escrita direta na fonte de
  escrita pode NÃO aparecer na tela até a re-projeção: massa de tela se planta
  pelo caminho da aplicação.
- Tipos de identificador que exigem codificação própria na consulta direta
  (por exemplo GUID binário em banco de documentos): `<tipo → como consultar>`.
  Consulta com tipo errado pode devolver ZERO sem erro; identifique massa por
  código de negócio legível quando existir.
- Massa para critério de REGRA sai da fonte que a regra consulta (rota,
  serviço), não da listagem da tela; histórico append-only — contar versões não
  é contar registros (itens DISTINTOS na versão VIGENTE).

## Cliente (web, mobile ou desktop)

Registre aqui as armadilhas medidas das bibliotecas de UI e de dados do
produto. Classes que costumam aparecer:

- **Retomada de consultas**: bibliotecas de cache de consulta podem pausar
  novas tentativas sem rede ou sem foco (aba oculta, app em segundo plano) —
  leia os dois estados no mesmo instante e o estado da consulta antes de
  concluir "não apareceu".
- **Valor padrão durante carregamento**: um padrão como `data ?? []` durante o
  carregamento faz o predicado AFIRMAR o extremo (vazio, zero); o par frio/quente
  isola; estado da consulta é dado da medição.
- **Componentes que exigem evento confiável**: bibliotecas de componentes
  acessíveis podem ignorar eventos sintéticos despachados por script; use a
  ação nativa da ferramenta de automação (clique real, toque real), e
  confirme que o estado mudou antes de culpar o produto. Componente
  `<nome>` → ação que funciona: `<ação>`.
- **Leitura de estado**: prefira o que o usuário vê (texto renderizado,
  captura, estilo computado) ao conteúdo bruto do DOM ou da árvore de
  componentes; referência a elemento envelhece entre renderizações.
- **Suíte do cliente**: contar arquivos no disco ANTES e exigir o mesmo número
  executado (exit 0 com "no tests" ou arquivo perdido por contenção de memória
  não é verde); limitar paralelismo do executor de testes quando ele perder
  arquivos sob contenção (`<opção medida>`); anunciar a execução; lembrar que
  carregadores de arquivo bruto podem ser cacheados pelo servidor de
  desenvolvimento.

## Vereditos

- Aceite = comentário auto-identificado NO PR (§14 do `workflow.md`) com SHA,
  cobre/não-cobre e evidências (ambiente, tenant, data/hora, SHA). Evidência de
  tela vai ao card pela forma que o guia adaptador do quadro descreve
  (`{{TICKET_GUIDE}}`).
- Reprovação legítima também é resultado: "o fix não age" e "o fix trocou o
  defeito" se provam com o PAR (sintoma antigo × operação no caminho feliz)
  e, quando possível, contraste contra o SHA base no MESMO ambiente.
