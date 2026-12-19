# Guia — cards no Jira

Guia adaptador do [workflow](../workflow.md) para projetos cujo quadro
(`{{TICKET_TOOL}}`) é o Jira. O protocolo é o mesmo: estados, portões, PR,
carimbos e registros não mudam. Este guia diz **somente** como cada operação
que o workflow descreve no quadro é feita no Jira. Para outra ferramenta de
tickets, crie um guia com estas mesmas seções e aponte `{{TICKET_GUIDE}}` para
ele.

## Acesso

- MCP do Jira (`{{TICKET_MCP_NAME}}`), conectado à sessão de quem opera a
  esteira, no site `{{TICKET_WORKSPACE}}` e projeto(s) `{{TICKET_PROJECT}}`.
- Toda escrita sai na conta do operador humano que controla os agentes. Não use
  outra conta, token alheio nem conta compartilhada.
- Se as ferramentas do MCP não estiverem no catálogo da sessão, pare e informe
  o bloqueio; não opere o quadro pela tela como substituto.

## Equivalências

| Workflow (quadro) | Jira |
|---|---|
| key do card | key da issue (`<PROJ>-<n>`, padrão `{{CARD_KEY_PATTERN}}`). Use essa forma em branch, título de PR, mensagens e `.agent-runtime/<PROJ>-<n>/`. |
| link do card | URL da issue no site do Jira |
| responsável | `assignee` com o `accountId` do operador; resolva o `accountId` por busca de usuário e confirme com o operador antes do primeiro claim — nunca adivinhe |
| status | status da issue, alterado por **transição** disponível para aquele tipo |
| iteração ativa | sprint ativa do board, confirmada na fonte |
| comentário | comentário da issue |
| anexo de evidência | anexo da issue, ou imagem inserida no comentário pela tela, quando o MCP não enviar arquivos (seção Evidência) |
| vínculo entre cards | issue links do tipo disponível no site |
| vínculo com o PR | link remoto para a URL do PR em `{{CODE_HOST}}` (ou integração de desenvolvimento, se configurada), mais a key no título e a URL no corpo do PR |

## Status e transições

- Descubra as transições disponíveis **por issue e por tipo** (por exemplo
  Tarefa, História e Bug); não suponha que compartilhem o mesmo workflow.
- Mapeie os estados da esteira sem inventar transições e mantenha esse
  mapeamento no registro da operação (`.agent-runtime/`).
- Card pendente não pode parecer elegível; use o status de espera disponível e
  registre o impedimento. Ausência de transição adequada não autoriza encerrar
  ou excluir o card.
- Se um status representar apenas a conclusão da esteira, diga na observação
  final que ele não implica merge nem implantação.

## Claim

O Jira não oferece escrita condicional por revisão em todas as integrações; a
coordenação do workflow (§4) é a guarda:

1. Releia responsável e status imediatamente antes de gravar. Se mudaram, emita
   `CLAIM_CONFLICT` sem mutação.
2. Atribua o operador e aplique a transição de trabalho.
3. Releia a issue por leitura independente e confirme os dois campos antes de
   criar branch e worktree.

## Escrita e releitura

- Create/edit não provam nada; só leitura independente. Confira em especial
  **descrição** e **sprint** depois de criar ou editar: automações do site
  podem alterá-las depois da gravação.
- Ao criar item autorizado (§16 do workflow), tarefa e bug entram na sprint
  ativa confirmada na fonte; história segue o planejamento aplicável.
- Comentários seguem o §14 do workflow (até quinze linhas, sem tabela de
  gates). Releia o comentário publicado conferindo uma âncora de conteúdo.

## Evidência

Anexe pelo MCP quando ele aceitar arquivos. Quando não aceitar, o QA insere a
imagem pela tela da issue, no navegador do operador, como imagem embutida no
comentário, e confere por leitura independente que o comentário contém a
imagem. As capturas ficam antes em `.agent-runtime/<PROJ>-<n>/evidencias/`, com
nome por critério. Sem sessão do Jira no navegador, o QA registra o bloqueio,
preserva as capturas e não afirma que anexou. O QA não digita senha nem faz
login no Jira.
