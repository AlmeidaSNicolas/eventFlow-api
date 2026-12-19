# Guia — cards no Azure DevOps

Guia adaptador do [workflow](../workflow.md) para projetos cujo quadro
(`{{TICKET_TOOL}}`) é um board do Azure DevOps. O protocolo é o mesmo:
estados, portões, PR, carimbos e registros não mudam. Este guia diz **somente**
como cada operação que o workflow descreve no quadro é feita no Azure. Onde o
workflow ou os papéis dizem "quadro", "key" ou "card", leia o equivalente da
tabela abaixo.

## Quando aplicar

O operador diz na primeira mensagem qual quadro operar. Se for um board do
Azure, este guia vale para todos os cards daquela fila. Uma sessão opera um
único quadro; não misture cards de ferramentas diferentes na mesma fila. Se a
referência recebida não deixar claro o sistema (por exemplo, só um número),
pergunte ao operador antes do claim.

## Acesso

- MCP `azure-devops`, configurado na máquina de quem opera a esteira.
  Organização `{{TICKET_WORKSPACE}}`, projeto `{{TICKET_PROJECT}}`. Em projetos com vários
  times, boards costumam ser **times** dentro do projeto, não projetos; confirme
  na tabela de boards em uso.
- Toda escrita sai na conta do operador humano que controla os agentes. Não use
  outra conta, token alheio nem conta compartilhada.
- Se as ferramentas `mcp__azure-devops__*` não estiverem no catálogo da sessão,
  pare e informe o bloqueio; não opere o quadro pela tela como substituto.
- O id do work item é global no projeto (`#<id>`); o board não entra nas
  chamadas. Leia com `wit_work_item` (`get`, `expand: Relations` quando
  precisar dos vínculos).

## Equivalências

| Workflow (quadro) | Azure DevOps |
|---|---|
| key do card | `<PREFIXO>-<id>`, com o prefixo do board (tabela no fim). Use essa forma em branch, título de PR, mensagens e `.agent-runtime/<PREFIXO>-<id>/`. |
| link do card | `https://dev.azure.com/{{TICKET_WORKSPACE}}/{{TICKET_PROJECT}}/_workitems/edit/<id>` |
| Épico / História / Bug / Subtarefa | Feature / User Story / Bug / Task filha (conforme o processo do projeto) |
| responsável | `System.AssignedTo` com o e-mail do operador; confirme a identidade com `core_get_identity_ids` antes do primeiro claim |
| status | coluna do board (seção Colunas) |
| iteração ativa | `System.IterationPath`; o time usa `@currentIteration` |
| comentário | `wit_work_item_comment_write` (`add`, formato `Markdown`) |
| anexo de evidência | imagem no comentário, anexada pela tela do work item no navegador do operador (seção Evidência) |
| vínculo entre cards | `wit_work_item_link_write`: `parent`/`child`, `predecessor`/`successor`, `related` |
| vínculo com o PR | link `hyperlink` para a URL do PR em `{{CODE_HOST}}` (ou vínculo nativo, se o repositório estiver no próprio Azure Repos), mais a URL do card no corpo do PR |
| critérios de aceite | campo `Microsoft.VSTS.Common.AcceptanceCriteria`; o resto da spec do card fica em `System.Description` |

## Colunas

Cada board pode mapear várias colunas para o mesmo estado. Por isso a esteira
move o card **gravando a coluna do board**, no campo `WEF_<id>_Kanban.Column`
daquele time (tabela no fim), e não pelo estado. Mudar só o estado leva o card
para a primeira coluna daquele estado, que em geral não é a desejada.

Regras:

- Grave a coluna e confira, na mesma leitura, `System.BoardColumn` e
  `System.State`. Quando o destino estiver em outro estado, grave o estado
  junto, conforme o mapeamento do board.
- Um work item pode ter campos de coluna de mais de um board, quando outro time
  enxerga a mesma área. Use somente o campo do board operado.
- Antes da primeira movimentação de uma sessão, confira que o mapeamento da
  tabela abaixo continua valendo (leia um card do board e compare as colunas).

Mapeamento da esteira para as colunas do board (os nomes abaixo são exemplos;
registre os nomes reais de cada board na tabela de boards em uso):

| Esteira | Coluna (exemplo) | Quem move |
|---|---|---|
| card ainda não refinado | Backlog | pessoa |
| card elegível: a fila do coordenador | Pronto para iniciar | pessoa |
| `CLAIMED` até `GATES_APPROVED`, incluindo ciclos de reprovação | Em desenvolvimento | dev, no claim |
| `BLOCKED` | Impedimento | coordenador; volta para Em desenvolvimento ao desbloquear |
| `PR_READY` | Pull Request | coordenador, depois de confirmar o PR em `{{CODE_HOST}}` |
| revisão humana do PR pediu mudança | Ajustes | pessoa; a esteira devolve para Em desenvolvimento ao retomar |
| depois do merge | colunas de homologação, liberação e fechamento | pessoas |

A fila do coordenador é a coluna de entrada (no exemplo, **Pronto para
iniciar**). Não use "sem responsável" como critério de elegibilidade quando o
Azure atribuir o card automaticamente a quem o ativa: nesse caso um card movido
por uma pessoa para a coluna de entrada já chega com responsável.

## Claim

O Azure aceita gravação condicionada à revisão do item, o que torna o claim
atômico:

1. Leia o card e guarde `rev`, `System.AssignedTo` e a coluna do board.
2. Se a coluna não for a coluna de entrada da fila, emita `CLAIM_CONFLICT` sem
   gravar.
3. Grave com `wit_work_item_write` (`update`), na mesma chamada: operação
   `test` em `/rev` com o valor lido, `System.AssignedTo` com o e-mail do
   operador e a coluna de desenvolvimento.
4. Se o Azure recusar pela revisão (HTTP 412), alguém mexeu no card entre a
   leitura e a gravação: emita `CLAIM_CONFLICT`.
5. Releia o card e confirme responsável e coluna antes de criar branch e
   worktree.

Use o mesmo `test` em `/rev` em toda movimentação de coluna.

## Tasks filhas

Se o processo do time exigir Tasks filhas por card (por exemplo uma para a
revisão de código humana e outra para o teste humano), registre os títulos na
tabela de boards em uso. Se faltarem no claim, o coordenador as cria com
`wit_work_item_write` (`add_child`) e confere por leitura. A esteira não fecha
essas Tasks; quem fecha é a pessoa responsável por cada revisão humana.

## Branch, PR e registro

- Branch: `{{BRANCH_PATTERN}}` com a key `<PREFIXO>-<id>`, a partir da base do
  workflow.
- Título do PR: `<PREFIXO>-<id>: <resumo>`. O corpo traz a URL do card.
- Depois de abrir o Draft PR, o dev adiciona o link `hyperlink` do PR no card e
  confere por leitura.
- Comentários seguem o §14 do workflow (até quinze linhas, sem tabela de
  gates). Leia o comentário publicado com `wit_work_item` (`list_comments`):
  o retorno da gravação não prova o conteúdo salvo.
- Não dependa de tags: a conta do operador pode não ter permissão para criar
  tags novas, e o Azure recusa o card inteiro quando isso acontece.

## Evidência

O MCP do Azure não envia anexos. O QA anexa as capturas pela tela do work item,
no navegador do operador (extensão de navegador conectada à sessão):

1. Gere as capturas na ferramenta de automação, como de costume, e grave-as em
   `.agent-runtime/<PREFIXO>-<id>/evidencias/` no repositório principal, com
   nome por critério (`ca<n>-<descrição-curta>.png`). Extensões de navegador
   costumam enviar arquivos só de pastas liberadas para a sessão; use a
   `.agent-runtime/` do repositório, não pastas temporárias ou de downloads.
2. Abra a URL do card no navegador em que o operador está logado no Azure.
3. Clique no editor de comentários, escreva o texto da evidência e envie as
   imagens pelo campo de arquivo do editor (o botão "Insert image"
   corresponde a ele). Salve o work item.
4. Confira por leitura independente com `list_comments`: o comentário deve
   conter um `<img>` por imagem, com `src` em `/_apis/wit/attachments/<guid>`
   e o nome do arquivo. Para conferir o conteúdo, baixe a imagem com
   `wit_work_item_attachment` (a pasta de destino precisa existir) e compare o
   hash com o arquivo enviado.

Imagem colada no comentário **não** conta em `System.AttachedFileCount`; esse
campo não serve para conferir evidência. Use a aba Attachments só para
arquivos que não sejam imagem.

Se o navegador não tiver sessão do Azure, o QA registra o bloqueio e preserva
as capturas em `.agent-runtime/`, conforme o §14; não afirma que anexou. O QA
não digita senha nem faz login no Azure.

## Boards em uso

Preencha uma linha por board operado. Confirme time, área e iteração com
`work` (`get_team_settings`) e o campo de coluna gravando um card de teste
antes de incluir o board.

| Board (time) | Prefixo | Área | Campo de coluna | Iterações | Colunas e estado de cada uma | Tasks filhas |
|---|---|---|---|---|---|---|
| `<time>` | `<PREFIXO>` | `<projeto>\<área>` | `WEF_<id>_Kanban.Column` | `<caminho ou "não criadas">` | `<coluna (estado)>, ...` | `<títulos ou "não usa">` |

A área padrão de um time pode manter o nome de um time antigo; registre a área
real onde os cards ficam. Se os cards da área também tiverem o campo de coluna
de outro board, anote esse campo como **não usado pela esteira**.
