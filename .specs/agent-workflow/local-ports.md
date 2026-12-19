# Inventário de portas locais

Este inventário sustenta `sandbox.localHostPorts` em `runtime.json` e só é
necessário no modo Docker Sandboxes, quando o QA precisa alcançar a partir do
sandbox um serviço executado no host. No modo local ele não é usado.

## Como levantar

Levante as portas em todo o repositório a partir das fontes executáveis da
stack do projeto (`{{LANGUAGES}}`, `{{FRAMEWORKS}}`), por exemplo:

- perfis de execução local e arquivos de configuração de desenvolvimento;
- arquivos `.env` versionados e configuração do servidor de desenvolvimento;
- configuração de testes E2E e de automação de UI;
- Makefiles, Dockerfiles, arquivos Compose e scripts de inicialização;
- referências locais executáveis (URLs `localhost:<porta>` em código e docs).

Registre a fonte de cada grupo para que a próxima atualização refaça a mesma
busca. Inventário incompleto não se compensa com curinga.

## Regra de endereço

- Processo iniciado dentro do sandbox: `localhost:<porta>`; não atravessa o
  proxy do host e não depende desta allowlist.
- Processo executado no host: `host.docker.internal:<porta>` dentro do
  sandbox; a política correspondente é `localhost:<porta>` porque o proxy do
  Docker traduz o hostname antes de avaliar a regra.

## Portas cadastradas

Preencha por grupo; mantenha a tabela e `sandbox.localHostPorts` iguais.

| Grupo | Portas | Fonte |
|---|---|---|
| Frontends, apps e ferramentas visuais | `<portas>` | `<arquivos consultados>` |
| APIs, jobs e workers | `<portas>` | `<arquivos consultados>` |
| Infraestrutura local (bancos, cache, filas, e-mail de teste) | `<portas>` | `<arquivos consultados>` |
| Outros serviços locais | `<portas>` | `<arquivos consultados>` |

Portas reservadas para serviços que ainda não fixam a porta em manifesto
próprio podem ser cadastradas, com a reserva documentada nesta tabela.

## Exclusão deliberada

As portas do daemon Docker por TCP (`2375` e `2376`) nunca são liberadas, mesmo
que apareçam em algum arquivo de infraestrutura do repositório. Expor essa
porta do host ao sandbox permitiria controlar o Docker do host e viola o
isolamento esperado. Aplique o mesmo critério a qualquer porta que dê controle
administrativo sobre o host.

Ao introduzir uma nova porta de desenvolvimento acessada no host, atualize
este arquivo e `sandbox.localHostPorts` no mesmo commit. Não use `localhost:*`
ou `**` para compensar inventário incompleto.
