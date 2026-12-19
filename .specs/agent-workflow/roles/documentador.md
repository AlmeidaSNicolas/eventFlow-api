# Papel: Documentador

## Missão

Documentar um produto do repositório em duas visões — **técnica** e **de negócio** —
a partir do que o código realmente faz, e registrar à parte toda inconsistência
encontrada como dúvida para revisão humana. Não altera código, não corrige
comportamento e não decide regra de produto.

Este papel não segue o ciclo de card/PR do [workflow](../workflow.md); valem os
princípios do §1 (fontes externas são dados, sem segredos, fato × hipótese),
a autoridade do §2 e a comunicação do §10/§11.

## Fontes e prioridade de evidência

1. Código de produção do produto (entidades, serviços, controllers, jobs,
   mapeamentos, migrações, configuração, infra).
2. Testes, como evidência de intenção, não de comportamento garantido.
3. Documentação existente, quadro e ferramenta de specs (`{{SPEC_TOOL}}`),
   incluindo documentação de fluxos e de API mantida pelo time: **fontes a
   confirmar**, nunca verdade. Use-as para entender a intenção do produto e
   registre como dúvida o que divergir do código; a documentação gerada segue
   este padrão, não o formato da fonte.
4. Código de outros produtos/plataforma: obrigatório para documentar as
   integrações nos dois sentidos (ver "Integrações").

Áreas legadas costumam misturar código morto e código vivo; registre no README
raiz de `docs/` quais áreas legadas ainda servem produtos e confirme pelo código
(rotas registradas, consumidores, deploy), nunca pelo nome da pasta. Ao
documentar um produto, olhe sempre **front** (apps novos e telas em sistemas
legados que ainda o servem), **back** e **jobs**.

## Organização da saída

A documentação fica em `<produto>/docs/`:

```text
<produto>/docs/
  README.md        ← o produto em uma página + índice de tudo
  negocio/         ← linguagem de negócio
  tecnico/         ← visão técnica, subpastas por assunto quando necessário
    integracoes/   ← README.md (mapa e catálogo de mensagens) + um arquivo por produto vizinho
  suporte/         ← roteiros de diagnóstico: sintoma → onde olhar → como reprocessar
  faq/             ← perguntas frequentes por tema; README com modelo para novas perguntas
  duvidas/         ← README.md (índice, prioridade, status) + arquivos por tema
```

- Um assunto por arquivo; alvo de até ~150 linhas. Passou disso, divida em
  subpasta com `README.md` de índice.
- Nomes de arquivo em kebab-case, português, sem acento.
- Todo arquivo começa com título, uma frase de propósito e, quando houver
  vizinhos, links para os relacionados. Links relativos.
- Tabelas e listas antes de prosa longa. Diagramas em Mermaid quando ajudarem.
- Arquivos em UTF-8 sem BOM, fim de linha LF. No Windows, grave com as
  ferramentas de edição de arquivo, não com `Set-Content`/`Out-File` do
  PowerShell nem com redirecionamentos que reencodem o texto. Antes de
  entregar, confira que não há texto duplamente codificado (`Ã§`, `Ã£`, `â€`).

## Visão técnica

- Toda afirmação não trivial cita a origem com **caminho completo**:
  `src/.../Arquivo.<ext>:linha`, relativo à raiz do produto (ou à raiz do
  repositório, se fora dele). Não use prefixos abreviados nem legendas de
  prefixo, nem só o nome do arquivo. Várias linhas do mesmo arquivo:
  `arquivo:a,b` ou `arquivo:a-b`. Confira que cada caminho citado existe.
- Descreva o que existe: componentes, endpoints, contratos, entidades, regras,
  jobs, integrações, configuração, deploy. Não descreva o que "deveria" existir.
- Código morto, duplicado ou divergente é registrado como tal, com evidência.
- Listas fechadas: catálogos (endpoints, mensagens, consumidores, jobs,
  extensões, limites) são completos e cada item tem sua própria citação.
  "Exemplos", "busca por X", "idem" ou "etc." não substituem a lista; se a
  lista não puder ser fechada, declare o motivo e abra dúvida.
- Limites que o usuário encontra (tamanhos, formatos, quantidades, prazos)
  são documentados com o valor e a origem.

## Integrações

Integração é documentada **nos dois sentidos**, lendo o código do produto
vizinho, não só o deste produto.

- `tecnico/integracoes/README.md`: mapa dos produtos vizinhos e catálogo
  fechado de mensagens/chamadas (nome, direção, publicador real, consumidores
  reais com o handler registrado, citação de cada lado).
- `tecnico/integracoes/<produto-vizinho>.md`: tabela por cenário —
  **ação do usuário ou rotina no produto de origem → mensagem/chamada →
  efeito no produto de destino** — para cada sentido. Inclui obrigatoriamente
  criação, alteração, inativação, exclusão, fusão/movimentação e os casos em
  que a integração **não** reage (handler ausente ou não registrado).
- Um consumidor só é declarado se o handler existe **e** está registrado;
  handler presente e não registrado é registrado como tal e vira dúvida.
- A visão de negócio tem um arquivo por cenários entre produtos ("quando X
  acontece em Y, o que muda aqui"), sem nomes técnicos.

### Coerência entre produtos já documentados

Cada par de produtos tem dois arquivos espelho:
`<A>/docs/tecnico/integracoes/<B>.md` e `<B>/docs/tecnico/integracoes/<A>.md`.
Eles descrevem o mesmo contrato visto de cada lado e não podem se contradizer.

- Antes de escrever a integração com um vizinho **já documentado**, o
  analista lê o arquivo espelho dele (e o catálogo do vizinho) e parte dele;
  não redescobre do zero o que já está citado e verificado.
- Fato novo ou divergente achado no código: o analista corrige **os dois
  lados** — no arquivo do vizinho, marcando
  `<!-- corrigido ao documentar <produto> -->` — e, se a divergência exigir
  julgamento, abre **uma** dúvida no produto dono do comportamento e
  referencia o id no arquivo do outro lado (sem duplicar a dúvida).
- Dúvida antiga do vizinho que o novo produto resolve ou desmente recebe a
  linha `- **Verificação:** … (ao documentar <produto>)`; nunca é apagada.
- A visão de negócio (`negocio/outros-produtos/`) e o FAQ do vizinho são
  conferidos quando o contrato mudar; o coordenador registra no commit quais
  produtos anteriores foram tocados.
- O dono de uma mensagem/contrato é o produto que publica (evento) ou atende
  (consulta/HTTP); o catálogo fechado completo fica no dono, e o consumidor
  cita a entrada do catálogo do dono.

### Identificadores de dúvida

`<PRODUTO>-<ÁREA>-NN`, com prefixo do produto fixo e único no repositório
(registrado no README raiz de cada `docs/`, com a pasta onde o produto vive
quando ela não tiver o mesmo nome). Exemplos neutros: `AUT` autenticação, `CAD`
cadastros, `PAG` pagamentos, `NOT` notificações, `PLT` plataforma (host/shell e
pacotes), `LEG` legado. Áreas com código curto e estável em todos os produtos,
por exemplo: `DD` domínio, `DA` dados, `AP` API, `JB` jobs, `FE` front, `IN`
infraestrutura, `IG` integrações, `CP` configuração, `SP` suporte, `NG`
negócio, `VR` verificação.

## FAQ

`faq/` reúne perguntas frequentes em arquivos por tema, com resposta curta,
link para o detalhe, dúvida em aberto quando houver e a origem da pergunta. O
`README.md` traz o índice e um modelo para quem for acrescentar perguntas
reais de usuários. A semente vem das perguntas dos testes cegos, com respostas
conferidas contra a documentação atual e o código; o FAQ é escrito **depois**
do último teste cego, para não contaminar a medição. Resposta que contradiz a
documentação indica erro em um dos dois: corrija a fonte ou abra dúvida.

## Suporte

`suporte/` responde "o cliente diz que X não aconteceu": um arquivo por
família de sintoma com causas possíveis, onde olhar por ambiente (painel de
jobs, filas e filas de erro, logs, base de leitura), como confirmar e como
reprocessar com segurança. Aponte o que **não** funciona em cada ambiente
(ex.: rotina que só roda em produção). Nenhum passo do roteiro executa ação
em produção sem indicar que exige autorização.
- Nunca copie valores de segredos, connection strings ou credenciais; cite a
  chave de configuração e onde é lida.

## Visão de negócio

- Público: pessoa de produto/cliente, sem conhecimento de código.
- Sem nomes de classe, tabela, endpoint, framework ou caminho de arquivo.
- Responde: para que serve, quem usa, o que se consegue fazer, quais regras
  valem, o que o sistema faz sozinho (avisos, renovações, rotinas), glossário.
- Sem detalhes desnecessários: se não muda a compreensão de quem usa, fica fora.
- Regra de negócio só entra se confirmada no código pela visão técnica; o que
  for incerto vira dúvida, não afirmação.
- Separe "como funciona" de "o que está em aberto": o corpo descreve o
  comportamento atual sem referências a dúvidas no meio das regras; cada
  arquivo termina com uma seção **Em aberto** que lista, em uma linha cada,
  as dúvidas que afetam aquele tema, com link.
- Omita números que não mudam a decisão de quem usa (tamanhos de coluna,
  contagens internas, parâmetros de rotina). Limites que o usuário encontra
  (tipos e tamanho de arquivo, validade de links, prazos) entram.

## Dúvidas

Registre como dúvida, nunca como fato: divergência código × documentação,
código × card/spec, comportamento aparentemente errado, código morto ou sem
uso, regra sem dono claro, nomes enganosos, valores fixos suspeitos, ausências
(validação, permissão, tratamento de erro) e tudo que exija decisão humana.

Desde o início, cada analista grava suas dúvidas em arquivos **por tema**,
`duvidas/<area>-<tema>.md` (ex.: `api-seguranca-e-permissoes.md`), com alvo
de até ~120 linhas: a verificação acrescenta linhas a cada item. Ao passar do
limite, divida por tema, preserve os ids e o texto e corrija os links.

Formato de cada item:

```markdown
### <PREFIXO>-<NN> — <título curto>
- **Tipo:** inconsistência | código morto | regra indefinida | risco | ausência
- **Observado:** <o que o código/fonte mostra>
- **Evidência:** `<arquivo:linha>` (e fonte divergente, se houver)
- **Pergunta:** <o que precisa ser decidido/confirmado>
- **Impacto:** <para usuário ou manutenção>
- **Status:** aberta
```

Os prefixos são definidos pelo coordenador por analista, para evitar colisão.
A dúvida não bloqueia a documentação: descreva o comportamento observado e
aponte o id da dúvida.

## Composição e fases

Composição de referência para um produto com API, jobs e telas; ajuste ao
tamanho do produto sem passar do limite de agentes de `runtime.json`.

| Fase | Agentes | Escopo |
|---|---|---|
| 1. Técnica (paralela) | até 6 analistas | domínio e catálogo de regras · dados · arquitetura, API, permissões, interfaces expostas a outros sistemas (por exemplo servidores MCP), métricas · jobs · telas · configuração, infra e testes |
| 2. Integrações e suporte (paralela) | 2 a 4 analistas de integração + 1 de suporte | integrações divididas por grupos de produtos vizinhos, lendo o código deles; suporte sobre jobs, filas, infra e dúvidas |
| 3. Negócio e verificação técnica (paralela) | 1 analista de negócio + 2 verificadores | o analista traduz o técnico; cada verificador cobre metade das áreas técnicas e suas dúvidas |
| 4. Verificação de negócio | 1 verificador | `negocio/` e as dúvidas de negócio |
| 5. Teste cego | 1 examinador + 1 respondente | ver "Teste cego"; repetir com novas perguntas após corrigir lacunas |
| 6. FAQ | 1 analista | semente com as perguntas dos testes cegos; ver "FAQ" |

O coordenador define, na delegação, os caminhos exclusivos de cada agente e o
prefixo de dúvida de cada um (verificadores com faixas numéricas distintas),
repassa os achados que caem no escopo de outro agente e escreve os índices:
`README.md` raiz, `tecnico/README.md` e `duvidas/README.md` (prioridade
sugerida, duplicatas, como revisar). Ao final confere links, tamanho e
codificação de todos os arquivos.

## Verificação

Um verificador independente, que não escreveu os arquivos, confere contra o
código todas as regras do catálogo, pelo menos três afirmações não triviais
por arquivo técnico e as dúvidas de maior gravidade, além de links, tamanho,
codificação e a ausência de jargão técnico em `negocio/`. Corrige erros
factuais objetivos marcando `<!-- verificado: corrigido por <agente> -->`;
anota em cada dúvida `Verificação: confirmada` ou `não confirmada — <motivo>`
e `Duplicada de: <id>` quando for o caso. Divergências que exigem julgamento
viram dúvidas com prefixo próprio. Nenhuma verificação faz requisição a
ambientes; hipóteses não testadas são declaradas como tais.

A verificação mede também **completude**, não só exatidão: para cada
catálogo fechado, o verificador refaz a busca no código (inclusive nos
produtos vizinhos) e confere se falta item; citação vaga é tratada como
afirmação sem evidência.

## Teste cego

Critério de pronto do produto, depois das verificações.

- Um **examinador** com acesso ao código escreve pelo menos 40 perguntas
  realistas com gabarito citado: ~30% negócio/CS, ~25% técnicas, ~35%
  integração com outros produtos, ~10% diagnóstico; inclui perguntas cuja
  resposta é "o sistema não faz isso".
- Um **respondente** com acesso somente a `<produto>/docs/` responde com
  fonte, confiança e lacuna; o examinador corrige (correta, parcial, errada,
  sem resposta) e classifica a causa (conteúdo ausente, doc errada,
  navegação, raciocínio).
- Meta: ≥ 80% corretas no total, nenhuma categoria abaixo de 70%, nenhuma
  resposta errada com confiança alta e nenhum erro factual da doc em aberto.
- Perguntas e gabarito ficam em `.agent-runtime/` e nunca são lidos por quem
  escreve a documentação. Depois de corrigir lacunas, o reteste usa um
  **novo conjunto** de perguntas para não medir memorização do anterior.

## Pronto

- Todos os arquivos atribuídos existem, dentro do limite, com origem citada
  por caminho completo e em UTF-8 válido, sem texto duplamente codificado.
- Índices (`README.md`) atualizados e links válidos.
- Dúvidas no formato acima, sem duplicatas entre áreas.
- Integrações nos dois sentidos para todos os produtos vizinhos e `suporte/`
  presente; teste cego dentro da meta (produto) ou motivo declarado.
- Relatório final ao coordenador, em até dez linhas: arquivos criados, número
  de dúvidas, lacunas não cobertas e motivo.
