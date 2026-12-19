# Medição e instrumentos

## Finalidade

Este guia descreve modos de falha de medição e como detectá-los. Não cria
obrigação nova: detalha o mecanismo por trás das exigências de qualidade de
medição do [workflow](../workflow.md) (§7, §8, §9). Vale para qualquer papel,
qualquer máquina e qualquer projeto. O que for específico de uma stack está no
apêndice final, e só lá.

Leia inteiro antes de medir. Cada item é uma regra: o modo de falha, como ele
aparece e o que fazer. Casos, números, cards e datas ficam no registro de
execução (§14 do workflow), nunca aqui.

## 1. Antes de aceitar um resultado

**Prove que o instrumento sabe devolver não-zero antes de aceitar um zero.**
"Não achei", "nenhum", "tudo limpo" e "nada mudou" são o que um instrumento mudo
devolve o tempo todo. Plante um caso que deve aparecer e exija que apareça; só
então o zero é resultado. Sem esse par, ausência e instrumento quebrado são a
mesma saída.

**Falha silenciosa tem a forma da boa notícia.** Comando sem erro, saída vazia e
exit zero são indistinguíveis de aprovação. A degradação parcial é pior que a
total: a ferramenta que perde parte da saída continua devolvendo algo com cara
de resposta, enquanto a total ao menos se denuncia. Diante de um resultado
limpo, pergunte por qual caminho ele seria produzido se o instrumento tivesse
falhado. Plausibilidade não é evidência: um resultado numericamente razoável —
"oito processos", "seis e seis" — atravessa a conferência justamente por não
chamar atenção. O sinal de alarme não é o valor estranho; é a ausência de
controle.

**Suspeite de TODOS e de NENHUM.** Resultado uniforme é o que um instrumento
quebrado produz por construção e o que o mundo raramente produz. Um resultado
intermediário, com a mesma origem defeituosa, não levantaria bandeira nenhuma —
o uniforme é a chance barata de perceber, e ela não se repete.

**Confira contagem pela lista nominal, nunca pelo total.** Total é resumo, e no
resumo um falso positivo cancela um falso negativo: sai um número certo por
composição errada, que ninguém reconfere justamente porque bate com o esperado.
Compare conjuntos — nomes, ids, caminhos — e diga qual item entrou e qual saiu.

**Instrumento morto e instrumento truncado têm assinaturas diferentes.** O
morto — opção não suportada pela implementação instalada, função ausente,
ferramenta que nem existe no ambiente — costuma devolver **vazio** ou uma
resposta **uniforme para N alvos**, e isso dá para desconfiar só de olhar. O
truncado — profundidade, `limit`, janela de tempo ou paginação menor que o
alvo — devolve números **plausíveis e variados sobre a coisa errada**, e nada
no resultado denuncia. Confira o recorte contra a extensão real do alvo, e
plante o controle positivo **na profundidade real**, não onde for conveniente
criá-lo: controle raso não testa recorte. Antes de concluir "não há", confirme
que a ferramenta existe (`command -v`) e que é a que você pensa (ver §3).

**Número da sua tabela contradito por medição pontual é evento, não detalhe.**
Uma leitura avulsa que discorda de uma linha é o sinal mais barato de que o
instrumento da tabela inteira está errado; reabra a tabela antes de seguir.

**Ambiente quebrado e código quebrado dão o MESMO vermelho.** Suíte que não
sobe por resolução de dependência falha igual a suíte que falha por defeito.
Ao medir vermelho — inclusive para decidir se uma falha é herdada da base —,
inclua na mesma execução ao menos um teste que você **espera passar**. Rodar só
os suspeitos é o desenho que não distingue as duas hipóteses.

**Desconfie de ordem de grandeza inesperada para cima E para baixo.** Um `cd`
que falha não aborta o script: o comando seguinte responde corretamente sobre o
diretório anterior — vazio num caso, um número grande e plausível no outro. Em
script que mede, use `cd <dir> || exit`. O vazio é tão suspeito quanto o número
inflado, e é o que menos se confere, porque zero parece uma resposta modesta.

**Mensagem de erro não é dado.** Um pipeline que conta linhas conta também a
linha de erro (`fatal: ...` vira "1 item"). Conte só sobre saída de um comando
cujo sucesso você conferiu.

**Antes de declarar que uma dependência compartilhada caiu, obtenha uma
segunda testemunha independente.** Uma leitura só é compatível com "o alvo
caiu" e com "o meu instrumento caiu". Mesma classe de erro em dois agentes, em
ambientes diferentes, indica o alvo; classe diferente ou sucesso do outro
indica o seu ambiente.

## 2. O sujeito da medição

**O sujeito da asserção não é o sujeito da frase.** Com frequência a asserção
recai sobre um objeto que CONTÉM o alvo: a tela em vez do campo, o corpo em vez
da linha, o seletor em vez do valor. Container só acrescenta casamentos, então
"casou" fica barato e mentiroso enquanto "não casou" continua confiável. Em
teste é pior, porque "casou" é verde. Ao ler uma asserção, nomeie o objeto sobre
o qual ela responde e compare com o objeto da pergunta.

**Presença quase nunca é o sujeito certo quando o texto também fala do passado.**
Existir não discrimina; o que discrimina é o papel da coisa naquele ponto.
Meça o papel.

**Um controle vale para a classe de objeto que ele exercitou.** Um controle pode
estar íntegro, ter os dois lados exercitados e ainda responder sobre outra coisa.
A pergunta de detecção é "sobre qual objeto ele responde?", diferente de "o que o
faria acusar?".

**Controle negativo que concorda com o positivo não está medindo nada.** Se os
dois lados dão o mesmo sinal, o instrumento não discrimina. Reporte que não
discrimina, em vez de emitir veredito.

**Asserção negativa precisa de prova de que o sujeito não está vazio.** "Não
contém" sobre nada passa sempre. O remédio usual — filtrar antes de comparar —
recria a vacuidade quando o filtro esvazia a fonte. Sempre que a evidência de
ausência for construída por filtro, meça e declare o que sobrou.

**O que responde pode não ser o que se nomeou.** Uma porta que responde não
prova qual serviço a atende. Um substituto de teste esquecido no ar pode devolver
sucesso com corpo vazio para **qualquer** caminho, inclusive um que não existe — e
então os dois lados de uma comparação aparecem igualmente sem dado, produzindo a
aparência exata de invariância. É um falso negativo perfeito: não quebra, não
avisa, e confirma o que se esperava.

O discriminante é barato: **peça ao serviço um caminho que não deve existir**.
Serviço honesto recusa; substituto complacente aceita. Faça essa pergunta **dentro**
da janela de medição, não só antes dela, e registre a identidade do serviço no
início e no fim — quando o serviço é de terceiro e está vivo, ele pode ser trocado
no meio, e aí os dois lados terão sido medidos contra coisas diferentes sem que nada
avise.

**Identidade se prova pelo OBJETO, nunca pelo rótulo.** O rótulo costuma ser
verdadeiro e responder a outra pergunta — e por isso não dispara erro:

| rótulo em que se confia | o que ele não prova | como se prova |
|---|---|---|
| nome de processo | de quem é o processo | PID resolvido, diretório de trabalho e executável lidos do processo |
| nome ou estado do card | que o conteúdo chegou | linha ou blob medido na base |
| nome do comando | qual binário executou | `type`/`command -v`, e a versão do que rodou |
| afirmação de isolamento em prompt ou documentação | que o ambiente tem a propriedade afirmada | medir o recurso: dono, data e arquivos alheios às suas convenções |
| alias ou descrição de perfil de teste | em qual tenant a sessão está | ler o tenant na própria aplicação depois de autenticar |
| nome de diretório de worktree | qual ciclo ele contém | o SHA do HEAD |

A pergunta que pega a classe não é "o número está certo?", é **"este número é
sobre o que eu penso que ele é?"**.

**Instrumento certo para o tipo de dado errado.** Oid de blob, oid de árvore,
digest de manifesto, hash de artefato emitido e checksum de arquivo têm a
mesma cara e **nenhum verifica com o comando do outro**. Antes de concluir que
um valor registrado não confere, confirme de que tipo ele é. Quem registra um
digest diz **como se refaz**; quem confere usa **aquela** receita.

**Quando o resultado esperado é um erro, todo erro do ambiente vira falso
positivo.** Mesmo status, motivos diferentes: um 400 do framework por entrada
malformada pelo próprio instrumento (por exemplo um arquivo de credencial com
várias linhas concatenadas) se parece com o 400 de negócio esperado; um 401
por sessão expirada se parece com a guarda funcionando. Confira o **corpo** e a
origem do erro, nunca só o status. E provoque a falha de um jeito que você
**conta** (interceptações, chamadas recebidas): cenário com contador zero é
medição não feita, não aprovação.

## 3. Grandezas, bases e comparações

**Muitas perguntas não são uma grandeza.** "Está limpo?", "mescla?", "passa?"
dependem de um parâmetro que a pergunta não nomeia: contra qual base, por qual
caminho, com qual ferramenta. Nomeie o parâmetro antes de medir. Quando duas
medições do mesmo par discordam e os dois instrumentos passam no controle
positivo, a divergência está na definição, não na execução — e discutir execução
nesse ponto não termina.

**Número que viaja sem a base vira boato.** Uma medição verdadeira contra uma
referência não declarada vira afirmação falsa ao ser repassada, sem ninguém ter
errado uma conta. Quem repassa medição alheia repassa a base junto, ou não
repassa.

**Declarar a base não impede a medição de envelhecer — faz o envelhecimento ser
legível.** É a diferença entre um aviso que o leitor sabe conferir e um em que
ele só pode acreditar. Registre também a janela da leitura.

**Dois números só se comparam se o COMANDO for o mesmo.** Medir o alvo com um
comando e a base com outro — build a frio contra build incremental, execução com
cache contra sem, escopo completo contra escopo filtrado — produz dois números
verdadeiros cuja diferença não significa nada. O sintoma engana: a diferença
costuma ser grande, e tamanho parece força de achado. Um número que muda muito
entre duas medições é mais provável de vir de método diferente do que de mudança
real. Ao comparar com a base, rode o mesmo comando dos dois lados, com as mesmas
opções, e diga qual foi; se não puder, diga que os números não são comparáveis,
em vez de reportar a diferença. É a mesma família do número que viaja sem a
base — o parâmetro que a comparação não nomeia: lá a referência, aqui o método.

**Medição acumulada mascara os pares.** Numa sequência, quando um passo falha os
seguintes não foram medidos: foram abortados — e abortado se parece com
reprovado no relatório. Se a pergunta é sobre pares, meça par a par.

**Inércia por margem de um ponto é sorte com prazo.** Quando "isto não afeta
nada" depender de uma fronteira numérica, escreva a distância até a fronteira.
"Inerte" e "inerte por 1" pedem decisões diferentes de quem lê.

**Confirmar a identidade da ferramenta pelo caminho do binário não confirma nada.**
Um invólucro de shell — função ou alias — intercepta a chamada e roteia para outra
implementação, com padrões próprios que podem pular arquivos inteiros em silêncio.
O utilitário que reporta o caminho consulta o sistema de arquivos, não a resolução
do interpretador, e por isso responde o binário enquanto quem executa é o invólucro.
Pergunte a **versão** ao comando como você o chama, e compare com a versão do binário
absoluto. Onde os dois discordarem, refaça com o caminho absoluto as medições cujo
resultado foi **ausência** — é nelas que um padrão silencioso vira conclusão errada.

**Ref local é foto velha — resolve-se a base no REMOTO, uma vez.** Refs locais e
de rastreamento podem estar dias atrás do remoto, e todos os comandos respondem
normalmente medindo a base errada; o remoto também anda durante a medição.
Resolva o SHA uma vez e meça contra ele, nunca contra o nome da ref:

```sh
BASE=$(git ls-remote origin {{BASE_BRANCH}} | cut -f1)
git fetch --no-write-fetch-head origin "$BASE"   # traz o objeto sem mover refs
git cat-file -t "$BASE"                          # confirma que o objeto chegou
```

Ancestralidade se responde com `git merge-base --is-ancestor <base> <head>`
(sim/não); contagens `--left-right` respondem outra pergunta e não o
substituem.

**Declare a GRANDEZA quando contar, e diga se os números somam.** Agentes que
contam "a mesma coisa" chegam a números diferentes quando medem grandezas
diferentes (aresta de import × sítio de chamada, por exemplo). Todo número de
varredura vem com a grandeza nomeada; ao citar o número de outro agente,
confira a definição dele ou diga que não conferiu. Somar grandezas diferentes
produz um total que ninguém mediu.

**Parcela que é resíduo faz a soma fechar sempre.** Número obtido por
subtração é **resíduo** e vai rotulado como tal; com um resíduo dentro, a soma
é verdadeira por construção e absorve exatamente o que o instrumento perdeu.
"O total fecha" é evidência **fraca**. Toda parcela apresentada como contada
precisa ter sido medida.

**Grandeza instável não é sinal.** Totais que variam entre execuções sem
mudança de entrada (por exemplo o número total de avisos de um build) não
servem como gate nem como evidência de regressão; o gate é zero erros. Aviso
específico, nomeado e reproduzível continua sendo achado legítimo.

## 4. O que sobrevive a uma correção

**Prosa sobrevive à decisão que a revogou.** Comentário, nome e título de teste,
descrição e documento continuam afirmando o que deixou de ser verdade — e
continuam verdes, porque ninguém executa prosa. Ao corrigir, varra por sítio e
não por memória: a mesma afirmação costuma ter mais de uma cópia, e a que sobra
é a que alguém vai ler.

**"Não versionado" e "efêmero" são modos de falha DIFERENTES — o que decide é o
alcance, não a sobrevivência.** Medição, laudo, matriz de falsificação e
evidência costumam ser escritos num diretório que não é versionado. Esse
diretório em geral **sobrevive** à recriação do ambiente — ele vive no sistema de
arquivos do host, não na árvore de trabalho descartável, e uma medição de
dispositivo separa os dois em um comando. O que ele **não** faz é chegar a outra
pessoa: por estar na lista de exclusão do controle de versão, não existe para
quem clona o repositório nem em outra máquina.

Confundir os dois modos faz o autor proteger a coisa errada. Um artefato pode
sobreviver ao ambiente e **não alcançar ninguém** — está no disco de quem
escreveu e em lugar nenhum mais; outro pode estar **versionado** e ainda assim
ser perdido, se ninguém o lê onde a decisão é tomada. A pergunta que substitui as
duas: **quem vai precisar disto, e o canal onde isto está chega até essa
pessoa?** Persistência é condição necessária e não suficiente; **alcance** é o
que decide.

O sintoma é traiçoeiro porque **nada quebra** — o autor relê o que escreveu,
confere que está lá e conclui que registrou; a perda só aparece meses depois,
para outra pessoa, que nem sabe que aquilo existiu. O laudo é documento de
trabalho; a conclusão é artefato: antes de encerrar, pergunte quais frases alguém
vai precisar **daqui a meses** e leve **essas** para um canal que alcance essa
pessoa — o corpo do pedido de mesclagem, o registro da tarefa ou o código,
conforme o caso. Detalhe de execução pode ficar onde está; **decisão, limite
declarado e razão de desenho, não.**

Esta regra é ela própria um caso de **conclusão certa por razão errada** (adiante
nesta seção): a ação — levar a nota para um canal que alcança — estava certa, e a
justificativa com que foi escrita — que o diretório seria apagado — era falsa. A
ação sobreviveu à medição; a justificativa não. Escrita só com a razão, a regra
ensinaria a proteger contra apagamento e a ignorar o alcance. Vale para quem
escreve regra: **confira a razão separadamente do resultado, inclusive quando o
resultado é o seu.**

**Quando a razão explica por que o CÓDIGO é assim, o canal durável é o comentário
no próprio código.** Nenhum outro é lido por quem vai alterar aquela linha. O
custo faz parte da regra e não é desculpa: acrescentar o comentário exige nova
versão do artefato, e a versão nova pode invalidar aprovações já dadas. Onde esse
custo existir, declare a intenção no canal durável disponível e registre onde a
nota deveria estar — em vez de gravar no efêmero e dar por resolvido, ou de
forçar uma versão nova por causa de um comentário.

**Conclusão certa por razão errada não fica vermelha em lugar nenhum.** O
veredito acerta e a explicação não; é a explicação que orienta a decisão
seguinte — a medição que se pede, o recurso que se provisiona. Ao aceitar uma
conclusão, confira a razão separadamente do resultado.

**Releia o artefato, nunca o eco.** Retorno de sucesso, resposta de criação que
ecoa o payload enviado, id devolvido, relato de outro agente: nenhum prova
mutação. O discriminante é a releitura independente do artefato, conferindo
âncora de conteúdo — não tamanho, id ou existência.

**Nunca suprima `stderr` de um comando cujo efeito você não vai reler.** Cada
armadilha isolada deixa duas pistas: a mensagem e o código de saída. Suprimir
stderr apaga a primeira, não reler apaga a segunda, e o que sobra tem a forma
exata do sucesso.

**"Inalcançável pelo dado real" não é "inalcançável".** Uma medição correta pode
mostrar que só o corpus de teste ou de demonstração exercita um caminho de
código; daí não segue que o caminho seja morto. O corpus de teste é alcançável —
por teste, por demonstração, por quem lê o código — e é justamente ele que as
guardas medem. Remover o caminho muda o que as guardas veem, e a mudança aparece
como regressão em outro lugar, longe da remoção. "Só o mock usa" é razão para
revisar o mock, nunca razão suficiente para apagar o caminho: antes de remover,
pergunte **quem observa aquele corpus** — se uma guarda o observa, a remoção é
mudança de comportamento medida por ela. O mesmo vale além de código, para dados
de exemplo, fixtures e ambientes de demonstração: **"ninguém real usa" e "nada
observa" são afirmações diferentes**, e só a segunda autoriza remover.

**A suíte pode ficar verde enquanto muda tudo o que a pessoa lê.** Testes de
comportamento observam efeitos, não redações: trocar rótulos, mensagens e avisos
costuma não derrubar caso nenhum, porque nenhum caso os cita. Antes de oferecer uma
suíte como testemunha de que "nada mudou", verifique **se ela chega ao texto** — se os
literais existem num único lugar e nenhum teste os menciona, ela não chega. O texto
visível então precisa de comparação própria, entre as duas versões, por conjunto e por
ordem.

**Amostra grande não substitui exaustão quando o espaço é pequeno.** Onde o
conjunto de entradas possíveis é enumerável, percorra-o inteiro em vez de sortear.
Medido em operação: uma reimplementação passou por amostragem e, no teste exaustivo
sobre poucos milhões de cadeias curtas, **divergia em oito** — todas de uma forma que
a amostra não sorteou. A versão errada teria sido publicada com evidência aparentemente
farta.

**Uma asserção pode ser vácua porque o próprio material já a satisfaz.** Quando um
caso verifica que a saída contém certo elemento, e o texto de apoio do caso **já contém
aquele elemento por acaso**, a verificação não pode falhar — e passa a parecer cobertura
onde não há nenhuma.

Medido em operação: num laço que percorria oito símbolos exigindo que cada um
sobrevivesse, **um deles já existia no prefixo do material** do caso. Trocar a
implementação para que aquele símbolo fosse descartado **não matava teste nenhum**;
trocar por um símbolo ausente do material matava. Sete discriminavam, um era enfeite.

A checagem é a mesma que se aplica a qualquer guarda: **mude a implementação de modo que
a asserção devesse falhar, e confirme que ela falha**. Onde o material do caso é texto
livre, prefira símbolos que **comprovadamente não ocorrem** nele.

**Verificador que falha calado produz exatamente o veredito que ele existe para
emitir.** Releitura de carimbo, de comentário ou de corpo de PR se faz com
instrumento que falha ALTO — e vazio não é falha alta. Antes de aceitar um "não
achei", exija que o mesmo comando **ache** um registro que você sabe existir, e
que um identificador inexistente devolva zero. Para comando de uso diário,
digitado de memória, a defesa que sobrevive é a verificação obrigatória depois
(releitura com âncora de conteúdo), não a lembrança da opção certa.

**Erro de ATRIBUIÇÃO de causa é mais resistente que erro de número.** Número
errado morre na reconferência; causa errada sobrevive a ela — quem refizer pelo
caminho certo encontra o valor certo, conclui que o autor se enganou e descarta
um achado verdadeiro. Ao publicar a cegueira de um instrumento, diga qual
**binário** executou, com versão e opções efetivas, não o nome que você
digitou.

**Identificador completado de memória é outro identificador.** Hash, oid, SHA,
digest e UUID não têm redundância. Identificador se cola, nunca se digita nem
se completa; se você só tem um prefixo, compare por prefixo e diga que é
prefixo. Quando uma guarda acusa algo que você jurava certo, o primeiro
suspeito é o dado que você forneceu a ela.

**Árvore limpa não prova ambiente íntegro.** `git status` responde sobre o que
é versionado e não vê dependências instaladas, artefatos de build, caches nem
túneis — exatamente onde uma limpeza em massa age. Serviço que continua no ar
prova o passado (o binário existia quando subiu). Depois de qualquer remoção em
massa, rode cada ferramenta que vai usar e leia a resposta.

## 5. Limites da ferramenta

**Listagens truncam em silêncio.** Muitas ferramentas têm limite padrão e não
avisam ao cortar: uma lista de N itens é indistinguível de um universo de N
itens. Passe o limite explicitamente e prove por um segundo caminho, comparando
conjuntos e não totais. A direção do erro ajuda: truncamento só subestima, então
"achei N" é piso — e "não existe nenhum" é justamente o que o instrumento
fabrica.

**Declare a unidade ao reportar um tamanho.** Contadores de "tamanho" devolvem
caracteres onde se lê bytes, ou o contrário; a conversão silenciosa muda o
veredito de quem compara.

**Fronteira de palavra quebra em texto acentuado.** Em locale que não trata
caracteres acentuados como parte da palavra, um padrão com `\b` casa o
**prefixo** de uma palavra acentuada — buscar `medi` como palavra isolada
encontra `medição`. Direção do erro: **infla**. Um resultado alto de padrão
ancorado em `\b` pede inspeção das ocorrências antes de virar conclusão.

**O mesmo identificador pode levar a destinos diferentes.** Onde a ferramenta
expõe operações por identificador, o identificador pode ser reaproveitado entre
categorias de objeto com significados distintos: a mesma chamada, aplicada a dois
objetos de tipos diferentes, leva cada um a um estado diferente. Descobrir o mapa
para um objeto e aplicá-lo a outro é suposição, não medição — e ela acerta por
acidente com frequência suficiente para não ser corrigida sozinha. Consulte as
operações disponíveis **para o objeto que vai receber a ação**, e registre o mapa
por categoria.

Corolário: um estado terminal só existe se a categoria daquele objeto o oferecer.
Quando não oferece, o terminal disponível **não** significa o que seu nome sugere, e
o registro precisa dizer isso explicitamente — caso contrário quem varrer depois vai
tratar o rótulo como prova de um fato que ele não estabelece.

**Tamanho de árvore com arquivos compartilhados não é aditivo, e depende da ordem
da medição.** Onde um gerenciador de pacotes liga arquivos por vínculo rígido a um
depósito comum, o utilitário de uso de disco conta cada bloco **uma vez por
invocação**: a primeira árvore da lista leva o compartilhado inteiro, e a segunda
aparece muito menor. Inverter a ordem inverte os números.

Medido: duas árvores deram `1,6 G` e `1,2 G` numa ordem, `1,8 G` e `866 M` na
inversa, e `1,6 G` e `1,8 G` medidas isoladamente. Nenhum dos pares soma o total.

**A pergunta "quanto eu libero apagando isto?" NÃO é respondida por esse número** —
apagar libera só os blocos **exclusivos** daquela árvore, que podem ser uma fração.
Um planejamento de espaço feito sobre a soma dessas medidas superestima o ganho, e a
diferença aparece depois, como espaço que não apareceu.

Para saber quem existe, a medida serve. Para decidir o que remover, meça o **espaço
livre antes e depois** de cada remoção, uma de cada vez.

**Voltar a um estado anterior quase nunca faz o que o nome sugere.** Dois modos de
falha já medidos, ambos silenciosos:

O comando que "guarda as alterações" devolve a árvore ao **ponto em que o ramo está
agora**, não à base contra a qual se quer comparar. Quem monta um par base × versão
assim compara **o mesmo lado duas vezes** e publica um delta que não existe — com o
rótulo da base por cima, que é o que faz o erro passar.

E restaurar **caminhos** a partir de um commit antigo **não remove** os arquivos que
naquele commit não existiam. Os arquivos novos permanecem e passam a ser executados
contra a implementação antiga, produzindo falhas que **não são do código nem da base**
— falhas fantasmas, que somem sozinhas quando alguém finalmente apaga os arquivos.

Em ambos, a defesa é a mesma: depois de "voltar", **confirme o estado pelo conteúdo** —
o identificador do commit em que a árvore está, e a lista de arquivos presentes — antes
de medir qualquer coisa.

**Busca textual em binário enxerga um alfabeto por vez.** Uma busca em ASCII
não vê a mesma cadeia gravada em UTF-16, e nenhum erro é emitido. Zero numa
busca de texto sobre binário só é resultado depois de um controle positivo
**nas duas codificações**.

**Invólucros de busca podem pular arquivos em silêncio.** Um `grep` que é
função ou alias do shell pode carregar opções embutidas — ignorar arquivo
tratado como binário (por exemplo texto em codificação não UTF-8) ou ignorar
caminhos excluídos pelo `.gitignore` numa varredura recursiva. Faça o controle
positivo achar algo **dentro** de um dos arquivos exóticos, não num arquivo
comum, e use o binário absoluto ou a opção que desliga o filtro quando o alvo
estiver nessas classes.

**Tabela de sockets tem duas famílias.** Um inventário de portas que lê só a
tabela IPv4 não vê serviços que escutam em IPv6 (vários servidores de
desenvolvimento escutam só ali). Leia as duas, ou confirme por uma requisição
com conteúdo discriminante.

**Artefato compilado pode estar atrás do fonte.** Listar ou rodar testes com a
opção que pula o build responde sobre o artefato compilado, não sobre o fonte.
Restaurou fonte, trocou de SHA, aplicou ou removeu mutação? O artefato ficou
para trás — e a lista menor que ele devolve tem a assinatura exata de "a suíte
perdeu arquivos". Pule o build só depois de um build cujo insumo você não
mexeu, e confira pela lista nominal.

**Liberar espaço não é o mesmo que criar folga.** Espaço livre global é medida
de todos os agentes; o que você pode atribuir a si é o delta do seu caminho.
Relate os dois números rotulados e separados, e não repita a limpeza porque o
global não mexeu. Exceção útil à regra do tamanho não aditivo: para arquivos
reais (não vinculados a um depósito comum), o tamanho medido antes de remover
coincide com o que a remoção devolve.

## 6. Estado vivo e trabalho concorrente

**`git stash` é do repositório, não da sua árvore.** `refs/stash` é compartilhado
por todas as worktrees: um `pop` pode aplicar o trabalho de outro agente na sua
árvore e um `drop` por índice destrói trabalho de quem você nem sabe que existe.
Para guardar estado, use worktree destacada ou commit local.

**Referência a estado vivo caduca sem avisar.** Ref local, head de branch, número
de item, contagem de arquivos: todos mudam sob você entre dois comandos. Resolva
o identificador uma vez, guarde-o e meça sempre contra ele.

**Matar o processo com o nome familiar pode não matar quem segura o recurso.**
Um invólucro e o processo real se parecem na listagem. Identifique pelo dono do
recurso — porta, arquivo, diretório de trabalho — e não pelo nome; depois prove
o par: o que devia morrer morreu, o que devia viver viveu.

**Filtro por linha de comando casa o próprio caçador.** Um padrão amplo o
bastante para achar o alvo costuma ser amplo o bastante para achar quem procura;
o resultado infla ou o comando se mata. Exclua o próprio processo do filtro.

**O ambiente pode injetar uma cadeia em TODA linha de comando — e aí o filtro
casa o mundo.** Onde o interpretador exporta uma variável a cada invocação, o
nome dessa variável aparece na linha de comando de **todos** os processos da
máquina. Um filtro que procure por essa cadeia — ou por qualquer subcadeia dela —
casa tudo, inclusive processos de trabalhos concorrentes que nada têm a ver com o
seu. Um filtro por três nomes de ferramenta devolvendo oito processos, dos quais
sete são de outro trabalho — um deles um navegador em medição ativa —, é
resultado plausível: nada nele denuncia o erro.

O perigo está no uso. Esse filtro costuma ser o passo imediatamente anterior a
encerrar processos, e ali um falso positivo não produz número errado em
relatório: **destrói a medição de outra pessoa**, que descobre muito depois e sem
causa aparente. É a regra anterior sobre o invólucro vista um passo antes —
identificar pelo nome e encerrar pelo nome são o mesmo erro em dois tempos:
primeiro se identifica errado, depois se encerra errado.

A régua é a mesma: identifique pelo **dono do recurso**, nunca pelo nome —
diretório de trabalho do processo, inode do socket, um marcador que você mesmo
plantou. Qualquer coisa que seja sua por construção. Nome de ferramenta é
atributo do mundo; dono é atributo seu.

Para saber se o ambiente faz isso, inspecione a linha de comando de um processo
que você **sabe** não ter relação com o seu trabalho. Toda cadeia que aparecer
ali é cadeia que o ambiente injeta em todos: o filtro precisa excluí-la
explicitamente — ou, melhor, não depender de nome.

**Encerrar a árvore não encerra o processo.** As precondições para remover um
espaço de trabalho olham para a árvore: sujeira não commitada, alcance do trabalho
no remoto, ausência de ocupantes. O processo que aquele trabalho deixou no ar vive
**fora** da árvore e sobrevive à remoção — segue ocupando porta, memória e, pior,
segue **respondendo**. Quem remove um espaço de trabalho fica devendo a varredura
dos processos daquele dono, identificados por diretório de trabalho, não por nome
de comando.

O mesmo vale para o instrumento: conteúdo **não versionado** dentro de um espaço de
trabalho descartável pode ser a única cópia do arranjo que produziu a evidência já
publicada. Remover sem olhar transforma um resultado publicado em algo
irreproduzível. Antes de remover, verifique o não versionado e preserve o que só
existe ali, num lugar que sobreviva.

**Filtro por linha de comando serve para achar candidatos, nunca para
decidir** — nem para contar, nem para matar, nem para autorizar. Ele casa quem
*menciona* o alvo: o shell que executa a busca, o watcher cuja linha de comando
embute o script, o próprio gate que se procura e se encontra. A decisão sai de
atributos do processo: executável, diretório de trabalho e memória residente.
Executável discrimina por construção; memória discrimina por limiar, e limiar
envelhece.

**Contenção se mede pelo consumo, não pelo escopo do comando.** "Arquivo único
não disputa" é falso quando o arquivo varre o repositório inteiro. Antes de
subir uma execução pesada, meça o que já está no ar pelo consumo real, e meça
**de novo no instante de subir**: a concessão foi dada sobre um retrato. Suíte
que trava sem produzir saída não é resultado — nem verde nem vermelho —, é
medição perdida, e se repete com a máquina livre. Anúncio de execução é
intenção; o estado se mede.

**"A porta está livre?" se responde pelo DONO DO SOCKET.** Nunca por bind de
teste (mede o instante) nem por nome de processo (mede texto). O caminho
medido é socket que escuta → inode → PID → diretório de trabalho e executável.
Matar o invólucro não derruba o listener; servidor sobrevivente é **pior** que
porta ocupada, porque responde — com o conteúdo de um SHA que você já
substituiu. Opção de porta estrita (o servidor recusa subir se a porta estiver
ocupada) é controle, não inconveniência: sem ela, o servidor escolhe outra
porta e você mede um processo que não subiu.

**Encerrar processo: prove o PAR.** Meça os dois lados — o que devia morrer
morreu, o que devia viver (de terceiros) segue vivo. Um lado só não distingue
"matei o certo" de "matei tudo" nem de "não matei nada". Quem mantém serviços de
pé aguardando ordem escreve no laudo a tabela de PID, diretório, porta, árvore,
SHA e TTL de sessão: se o agente cair, é ela que permite o encerramento sem
adivinhação, e encerrar é só por PID dessa tabela.

**Ausência de processo mede o instante, não o ciclo de vida.** Um agente entre
turnos não tem processo e pode voltar; o lock na worktree declara essa
intenção. Remoção exige também que o dono tenha encerrado ou declarado que não
volta.

**Diretório temporário "isolado" pode ser compartilhado de fato.** Antes de
confiar na documentação, meça quem mais escreve ali. Arquivos de trabalho levam
a key do card e o papel no nome; remoção nesse diretório é só por nome
explícito, nunca por curinga; antes de ler de volta, confirme pelo conteúdo que
o arquivo é seu. Perder arquivo dá sinal; ler o do vizinho não dá nenhum.

**Saída longa se captura em arquivo, nunca num `tail` no meio do cano.** O
cano fecha, a contagem não é obtida, e número não obtido não vira "0
regressões". Para a lista de falhas, prefira o relatório estruturado do
executor de testes gravado em arquivo.

**Aviso que não chega não é aviso.** Quando o protocolo exige anunciar, o
endereço faz parte do protocolo: confira como o agente principal é endereçado
na ferramenta de equipe (por exemplo, no Claude Code o coordenador é a conversa
principal, `main`, não um nome de papel). Se o envio falhar, diga isso no
carimbo — é a diferença entre "não avisei" e "avisei e o canal caiu".

**Teto de tempo no caso não governa custo de importação.** Se o caso é rápido e
a execução demora, o custo está na coleta ou na importação do módulo, e
aumentar o teto do caso esconde a pergunta. Meça a duração do caso antes de
mexer no teto; quando o teto for a correção, escreva o número com o motivo.

## 7. Sessões, tenants e dados de teste

**Sessão compartilhada contamina em silêncio.** Trocar o tenant ou o contexto
de uma sessão usada por mais de um agente pode mudar o que o outro vê, sem
erro, sem 401 e com dados reais de outro tenant. Disciplina: anunciar a janela
antes, anunciar de novo ao trocar e ao voltar, e anotar em cada caso do carimbo
em que tenant ele rodou. Não assuma contaminação nem imunidade: confira o
tenant nas capturas dos dois extremos.

**O artefato de sessão congela o tenant de quando foi gravado.** Renovar
prolonga a validade e não muda o tenant; para mudar, troque e exporte de novo.
Um artefato pode conter várias origens, cada uma com um token diferente; subir
o cliente numa origem que carrega token antigo **entra** com o tenant errado e
parece ter funcionado. Ao entregar um artefato de sessão, diga a origem que
carrega o token corrente, o tenant e a hora; ao usar, confirme o tenant na
própria aplicação antes do primeiro caso. Renovação no mesmo tenant não é
deriva; o sinal de deriva é o tenant ou a unidade **mudando de valor**.

**TTL faz parte da medição.** Um 401 depois do vencimento é expiração, não
regressão. Quem renovou anota a hora e avisa; perto do vencimento, renove antes
de medir e diga que renovou.

**Fixture se descobre por varredura, não se supõe por representatividade.**
Varra por leitura antes de plantar: dado plantado prova que o código lida com o
que você construiu.

**O par que decide fica no mesmo tenant e na mesma sessão.** Para provar um
vazio verdadeiro, o controle positivo (o mesmo instrumento achando N onde
existem N) roda no mesmo tenant e na mesma sessão, eliminando "mudou o
ambiente" como explicação. Leia o vazio duas vezes, com intervalo declarado:
idêntico e sem indicador de carregamento é vazio; diferente é carregamento
fotografado cedo. A guarda que aborta ao perceber que mede o sujeito errado
vale mais que o número.

**Massa degenerada absolve implementação errada e mata o controle positivo.**
Pergunte quantos elementos distintos o cenário precisa ter para que uma
implementação errada falhe; se a massa não chega lá, declare a degenerescência
como limite e nomeie o que ficou sem medir. Cobertura parcial nomeada vale mais
que cobertura total afirmada. Prova de ausência por identificador se faz com um
valor sabidamente fora do universo (por exemplo `MAX+1`) devolvendo zero.

**Testemunha do lado do servidor.** Para provar que uma consulta é traduzida
para o banco em vez de materializada em memória, cliente e ORM são a mesma
testemunha falando duas vezes. Estatísticas do próprio servidor de banco
(linhas examinadas por consulta, com linha de base antes do cenário) não
participam dessa conversa.

**Reuso de serviço alheio tem três perguntas.** Avisar o dono (cortesia
obrigatória); provar de qual árvore e SHA aquele serviço serve (porta de outro
agente serve o delta do card dele); e exercitar **a rota que a sua medição vai
usar**, não só a de identificação — processo abandonado pode responder à
identificação e falhar na rota real. Com mais de uma instância no ar, compare
as duas na mesma rota, no mesmo instante.

**"No ar" se prova por conteúdo discriminante.** Status 200 não prova o serviço
certo: fallback de SPA, proxy e substituto de teste respondem a qualquer
caminho. Escolha uma resposta que só o serviço certo, no estado certo, dá
(tamanho de corpo diferente do fallback, campo de identificação, símbolo do
código) e confira o controle negativo (rota inexistente recusada).

**Degradação tem estágios; a classe do erro diz onde procurar.** Ao reportar
falha de dependência, escreva a classe e a hora de cada estado na ordem em que
apareceram (responde com erro → timeout → não invocável), nunca só o último. Em
falha de autenticação, relata-se a classe, nunca a mensagem, que pode conter a
credencial.

**Sonda com relógio curto mede o relógio.** Ausência lida por sonda só vale com
duas leituras espaçadas e o intervalo declarado. Elementos efêmeros (avisos que
somem sozinhos) e propagação assíncrona exigem janela compatível com a duração
do fenômeno.

## 8. Mutação, transferência e proveniência

**Prova de mutação é sobre o CONTEÚDO do arquivo depois do gesto.** `git diff`
responde sobre a relação entre árvore e índice: vazio quando a mutação não
chegou ao disco e vazio quando ela foi aplicada por um comando que também mexe
no índice. Contador de substituições conta a intenção, não o efeito. Use
`git hash-object <arquivo>` ou leia o trecho mutado. Verde de mutação é o
resultado que favorece quem está com pressa: o pior lugar para um instrumento
frouxo.

**Árvore suja é controle positivo natural.** Antes do commit, a diferença que o
comparador precisa saber achar já existe; exercite-o nela:

```sh
git ls-files -z | while IFS= read -r -d '' f; do
  a=$(git rev-parse "HEAD:$f" 2>/dev/null) || continue
  b=$(git hash-object "$f") || continue
  [ "$a" = "$b" ] || echo "diverge: $f"
done
```

Aqui o descarte de `stderr` é legítimo porque o vazio não é interpretado: o
`|| continue` trata a falha explicitamente.

**Para provar "só comentário", compare o artefato EMITIDO, com controle.**
Contar linhas de comentário por heurística erra (linhas de continuação de
blocos de documentação contam como código; contagem de avisos inclui o
sumário). Compare o hash do artefato emitido pelo compilador ou transpilador nas
duas pontas — e, antes, resolva o binário e confirme que ele responde fora do
pipe. **`e3b0c44298fc1c14...` é o sha256 da entrada vazia**: quando ele
aparecer, nada foi lido. Controle positivo obrigatório: mutar algo executável
tem de mudar o hash. Onde o artefato embute metadados de identidade (SHA do
commit, timestamp, identificador de módulo), hash de arquivo nunca transfere
entre SHAs; compare uma representação sem esses metadados (por exemplo o corpo
compilado por método).

**Discriminante precisa sobreviver à transformação.** Ao provar proveniência no
que é servido, e não no fonte, lembre que transformações reescrevem literais
rotineiramente (`undefined` → `void 0`, booleanos encurtados, templates
convertidos). Se o discriminante der zero, desconfie do recorte antes do SHA.

**Transferência e proveniência pedem artefatos diferentes.** "O delta mexeu em
código executável?" se responde com o emitido idêntico; "estou olhando o SHA
novo?" não, porque num delta só de comentário o emitido é idêntico por
construção. Antes de usar um artefato como discriminante, pergunte: *o que
estou tentando provar implica que este artefato NÃO muda?* Se implicar, ele não
prova onde você está — vá ao fonte (texto novo presente, blob diferente).

**O que atravessa métodos é a relação de identidade, nunca o valor.** Os mesmos
bytes apresentados ao compilador de dois jeitos (dentro da worktree, onde ele
descobre a configuração do projeto, e fora dela) produzem hashes diferentes.
Hash de emitido só compara dentro do mesmo método, e quem publica um hash
publica como apresentou o arquivo. Receita auto-consistente: `git show
<sha>:<arquivo>` → arquivo temporário → compilador, nos dois lados. Achado que
invalida um método não invalida automaticamente as medições feitas com ele:
verifique sob quais condições cada uma foi feita.

## 9. Receitas e regras

**Entre uma regra e uma receita, a receita vence** — é ela que se copia e se
executa. Uma regra registrada ao lado de um comando que causa a falha que ela
manda temer não protege ninguém. Ao registrar regra sobre instrumento, varra o
próprio guia atrás de receitas que a violem e corrija-as na mesma passagem.
Corrija a receita no lugar, conforme o §20 do workflow; quando a forma antiga
for plausível de ser reintroduzida, deixe junto da receita uma linha com a
forma revogada e o motivo, sem narrativa.

## Apêndice — armadilhas da stack do projeto

Registre aqui as armadilhas medidas da stack de `{{PROJECT_NAME}}`
(`{{LANGUAGES}}`, `{{FRAMEWORKS}}`, `{{PACKAGE_MANAGER}}`, `{{CODE_HOST_CLI}}`),
uma por item: o modo de falha, como ele aparece e o que fazer. Vale para quem
trabalha nesta stack; não generalize para outra. O que já tem receita em
[`configuracao-ambiente.md`](configuracao-ambiente.md) é apontado, não
repetido. Casos, números, cards e datas continuam fora daqui (§14 do
workflow).

Exemplos de itens deste tipo, válidos quando `{{CODE_HOST}}` for GitHub e
`{{CODE_HOST_CLI}}` for `gh`:

- **`gh pr list` tem limite padrão de 30.** Passe `--limit` explícito e confirme
  o conjunto por um segundo caminho antes de afirmar totais ou ausência.
- **`gh pr view --json files` tem teto de 100 arquivos, sem aviso.** Para PR
  maior, use `gh api repos/<owner>/<repo>/pulls/<n>/files --paginate`.
- **`gh pr edit` pode falhar por erro de subsistema não relacionado ao
  conteúdo e deixar o corpo antigo publicado.** Releia o corpo depois de editar
  e, se falhar, grave pela API REST (`gh api ... -X PATCH`).
- **`gh api -f body=@arquivo` grava o literal `@arquivo`.** Para ler o arquivo
  use `-F` ou `--body-file`; a chamada devolve sucesso nos dois casos, então
  releia por âncora de conteúdo, não por tamanho.
- **`gh api ... --jq` não aceita `--arg`** e devolve vazio, que se lê como
  "registro ausente". Filtre o JSON com outra ferramenta, com controle
  negativo e positivo.
- **`gh api ... issues/<pr>/comments/<id>` não existe** e devolve 404 com corpo
  vazio, que se lê como "comentário ausente". Comentário de PR por id é
  `repos/<owner>/<repo>/issues/comments/<id>`, sem o número do PR.
