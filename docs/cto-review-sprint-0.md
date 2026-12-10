# Review CTO: Sprint 0 do EventFlow (branch chore/sprint-0-setup)

## Veredito

**Aprovar com ajustes.** A base é sólida e fiel ao README (SQL e Docker bem pensados). Mas 3 pontos precisam ser corrigidos antes do merge, senão a primeira execução pela IDE falha e o Sprint 1 trava na segurança.

Checagens feitas: `./mvnw -q validate` passa. As dependências resolvem: Boot 3.5.16, Hibernate 6.6.53, Flyway 11.7.2, springdoc 2.10.1 (compilado contra Boot 3.5.16), jjwt 0.12.7, Testcontainers 1.21.4, driver PG 42.7.11. `docker compose --env-file .env.example config` renderiza. Sem `.env`, o compose falha com a mensagem esperada do `:?`.

---

## Bloqueadores

**B1. Spring Security e jjwt entram no Sprint 0, mas o roadmap os coloca no Sprint 2** (`pom.xml:65-90`, `pom.xml:112-117`)
- Problema: sem um `SecurityFilterChain` próprio, o Boot aplica a cadeia padrão. Com o actuator presente, quem monta essa cadeia é `ManagementWebSecurityAutoConfiguration`, que deixa `/actuator/health` público e exige autenticação em todo o resto, com form login, HTTP Basic e senha gerada no log. Consequências no Sprint 1:
  - O Swagger UI e `/v3/api-docs` redirecionam para `/login` ou devolvem 401.
  - Todo POST/PUT/DELETE do CRUD responde 403 por CSRF, mesmo enviando a senha gerada.
  - Todo `@WebMvcTest` carrega a segurança e exige `@WithMockUser` e `csrf()`.
- Também: o comentário em `pom.xml:65-66` ("locks every endpoint") é impreciso, porque o health continua aberto. Quando o Nicolas criar a própria cadeia no Sprint 2, essa auto-config se desliga e o health passa a ser protegido, a não ser que ele o libere com `permitAll`.
- Por que importa: ou ele escreve uma configuração de segurança "provisória" antes de estudar segurança, ou passa o Sprint 1 brigando com 401/403. Os dois caminhos contradizem o roadmap. Além disso, um commit "feat: add Spring Security + JWT" no Sprint 2 conta uma história melhor no git log.
- Correção: remover agora `spring-boot-starter-security`, os 3 artefatos jjwt, a propriedade `jjwt.version` e `spring-security-test`, e adicioná-los no Sprint 2. Nesse momento, decidir também entre jjwt e `spring-boot-starter-oauth2-resource-server`, que é o suporte JWT nativo do Spring (boa pergunta de entrevista).

**B2. Senha padrão do banco diferente em cada arquivo** (`application.yml:10`, `.env.example:9` e `:19`, `docker-compose.yml:21`)
- Problema: `application.yml` usa como padrão `eventflow`, o `.env.example` usa `change-me` e o compose não tem padrão. O comentário em `application.yml:6` ("matching docker-compose") está errado. Se o Nicolas rodar pela IDE sem configurar as variáveis de ambiente, a app conecta com `eventflow` num container criado com `change-me` e falha com `password authentication failed`.
- Por que importa: é a primeira execução dele, e o erro aponta para o banco, não para a configuração.
- Correção: uma fonte só.
  - Tirar o padrão de `DB_PASSWORD` do `application.yml`, para que a app falhe na hora se a variável faltar. É a mesma filosofia do `:?` do compose e da regra "segredo sem default" do PortfolioSync.
  - Colocar os valores locais (URL, usuário, senha igual ao `.env.example`) em `application-dev.yml`, de modo que rodar com o perfil `dev` baste.
  - Corrigir o comentário.

**B3. Pacote base indefinido** (`application-dev.yml:15-16` vs `pom.xml:15`)
- Problema: o logging usa `com.eventflow`, o groupId é `dev.nicolasalmeida` e o PortfolioSync usa `io.github.almeidasnicolas.portfoliosync`.
- Por que importa: o pacote precisa ser decidido antes da primeira classe Java. Mudar depois é um refactor em todos os arquivos. Do jeito que está, o DEBUG do próprio código nunca aparece. `dev.nicolasalmeida` só se justifica se ele for dono do domínio `nicolasalmeida.dev`.
- Correção: adotar `io.github.almeidasnicolas.eventflow` (ele controla esse namespace e fica coerente com o PortfolioSync), com groupId `io.github.almeidasnicolas`, e atualizar a chave de logging de `application-dev.yml` para esse pacote.

---

## Ajustes recomendados

**A1. Porta 5432 colide com o PortfolioSync** (`docker-compose.yml:22-23`)
- O `compose.yaml` do PortfolioSync também publica `5432:5432`. Com os dois rodando, o segundo `up` falha com "port is already allocated".
- Correção: publicar o EventFlow na porta 5433 do host, de preferência parametrizada no `.env`, e ligada só em 127.0.0.1 para não expor o banco na rede local. Ajustar o `DB_URL` local para a mesma porta. Dentro da rede do compose continua `postgres:5432`.

**A2. SQL diverge do README em nulabilidade** (`V1__create_schema.sql:61`, `:91`, `:92`)
- No README, só `comment` e `checked_in_at` estão marcados como NULL. Isso implica que o resto é NOT NULL, tanto que `location` saiu NOT NULL. Mas `events.description`, `sessions.speaker` e `sessions.room` saíram nullable.
- Do ponto de vista de produto faz sentido: descrição opcional, palestrante e sala podem estar "a definir". Mas o README é a fonte de verdade.
- Correção: manter nullable e marcar "NULL" nessas 3 colunas no mermaid. Aproveitar para registrar no README as constraints extras que o SQL adicionou: `ends_at > starts_at` em events e sessions, `capacity > 0`, `reserved_seats >= 0` e os DEFAULTs de role/status. São boas adições, só não estão documentadas.

**A3. `ON DELETE CASCADE` de agenda_items → registrations quebra o contador de lugares** (`V1__create_schema.sql:176-177`)
- `reserved_seats` é um contador desnormalizado. Se uma inscrição for apagada, os itens da agenda somem por cascade sem decrementar `reserved_seats`, e a sessão fica com lugares "fantasmas".
- A política do próprio arquivo diz que inscrição não se apaga (cancela-se com status). Mesmo assim, o cascade deixa esse caminho perigoso aberto.
- Correção: trocar para `RESTRICT`. Toda remoção de item de agenda passa então pelo service, que libera o lugar. O cascade a partir de sessions (`:178-179`) pode ficar: a sessão some junto com o contador.
- O V1 ainda não rodou em lugar nenhum, então editar agora é seguro. Depois do primeiro `flyway migrate` fora da máquina dele, só com V2.

**A4. IntelliJ: módulo não-Maven versionado** (`.idea/eventflow-api.iml`, `.idea/modules.xml`, `.idea/misc.xml` já estão no git)
- O `.iml` versionado declara um módulo Java simples, sem `src/main/java` como fonte e sem dependências. O `misc.xml` fixa o JDK local `homebrew-21` e saída em `out/`. O novo `.gitignore:27` ignora `*.iml`, mas isso não afeta arquivos já rastreados.
- Correção:
  - Tirar `.idea/*.iml`, `modules.xml` e `misc.xml` do índice (fica no disco) e deixar o `.gitignore` cuidar deles. Ou simplesmente ignorar `.idea/` inteiro.
  - Reabrir o projeto pelo `pom.xml` ("Open as Project" ou "Add as Maven Project").

**A5. README "Running locally" ainda vazio** (`README.md:159`)
- O roadmap do Sprint 0 promete as instruções de setup.
- Correção: preencher com `cp .env.example .env`, `docker compose up -d`, rodar com perfil `dev`, `docker compose --profile app up --build`, e as URLs do health e do Swagger. É documentação, então pode ser escrito para ele.

**A6. Cache do Maven no build Docker** (`Dockerfile:17`, opcional)
- `dependency:go-offline` não baixa tudo (plugins e providers do surefire são resolvidos depois), então parte do download se repete.
- O `# syntax=docker/dockerfile:1` já permite um cache mount do BuildKit em `/root/.m2` nos dois `RUN` do Maven.
- Baixa prioridade: o build atual funciona.

**A7. Comentário do `.env.example` possivelmente desatualizado** (`.env.example:15-16`)
- Versões recentes do IntelliJ aceitam um arquivo `.env` direto no campo "Environment variables" da run configuration. Confira na sua versão antes de instalar o plugin EnvFile.
- Com B2 resolvido (valores locais no perfil `dev`), basta ativar o perfil, e esse trecho pode ser simplificado.

---

## Pontos de atenção para o Nicolas (ao escrever o Java)

1. **Sem classe `@SpringBootApplication`, nada empacota nem sobe.**
   - `./mvnw package`, `./mvnw spring-boot:run` e `docker compose --profile app up --build` falham no `repackage` com "Unable to find main class".
   - O `validate` passa. A primeira tarefa Java é essa classe, no pacote base de B3. Todas as outras classes ficam em subpacotes dela, por causa do component scan e do entity scan.
2. **`ddl-auto: validate` (`application.yml:17`).** Com zero entidades a validação passa. Cada entidade nova é conferida contra o V1 no startup. Tipos que passam e que falham:
   - IDs `BIGINT` → `Long`, com `GenerationType.IDENTITY`. `GENERATED ALWAYS` (`V1:35`) significa que nunca se envia id. Fixtures de teste com id fixo precisam de `OVERRIDING SYSTEM VALUE`.
   - `TIMESTAMPTZ` → `Instant` (ou `OffsetDateTime`). **`LocalDateTime` falha** no validate (espera `timestamp`, encontra `timestamptz`).
   - `reviews.rating SMALLINT` → `Short`. **`Integer` falha.** Conferido no Hibernate 6.6.53: um campo `Integer` não aceita coluna `int2`. O comentário em `V1:195-196` está correto.
   - `qr_token UUID` → `java.util.UUID`, gerado no Java antes do persist (`V1:128-131`).
   - role/status → enum com `@Enumerated(EnumType.STRING)`. Nunca `ORDINAL`.
   - `capacity`/`reserved_seats` `INTEGER` → `Integer`/`int`.
3. **Os DEFAULTs do banco não valem para inserts do Hibernate.** `role`, `status`, `reserved_seats`, `created_at`, `registered_at` e `added_at` têm DEFAULT no SQL, mas o Hibernate envia todas as colunas no INSERT, inclusive as que estão `null`. Resultado: violação de NOT NULL.
   - Pergunta: o que o banco recebe se você não setar `status` na entidade?
   - Saída: inicializar o campo na entidade, usar `@PrePersist`, ou `@CreationTimestamp` para os timestamps.
4. **O ON DELETE fica no banco, não no JPA.** Não replicar com `cascade = REMOVE` ou `orphanRemoval` no `@OneToMany` sem pensar. O Hibernate não sabe do cascade do banco (existe `@OnDelete` para isso). Na dúvida, relacionamentos `@ManyToOne(fetch = LAZY)` do lado filho e nada de coleções bidirecionais por enquanto.
5. **Constraints nomeadas → 409.**
   - `uk_registrations_user_event`, `uk_reviews_user_session` etc. chegam como `DataIntegrityViolationException`. O `@ControllerAdvice` do Sprint 1 pode mapear isso para 409, olhando o nome da constraint na causa.
   - Pergunta: e se a violação vier de `ck_sessions_reserved_seats`? 409 também, ou 500?
6. **Spec ambígua para o Sprint 3/4: qual ação consome um lugar?** A capacidade está na sessão, mas a inscrição é por evento. Pelo modelo, o lugar é reservado ao adicionar o `agenda_item`. Decida e registre no README antes do Sprint 3, porque isso muda onde fica o `UPDATE ... WHERE reserved_seats < capacity` e quem devolve o lugar (remover item da agenda, cancelar inscrição).
7. **Check-in atômico (`V1:135-137`).** O exemplo do comentário só filtra `checked_in_at IS NULL`.
   - Pergunta: uma inscrição `CANCELLED` consegue fazer check-in com esse UPDATE?
   - Inclua o status no WHERE.
8. **Reviews apontam para user, não para registration.** É fiel ao README, mas a regra 4 ("só quem fez check-in") fica 100% no service. A agenda faz o oposto (aponta para registration para tornar a regra estrutural). Saiba justificar a diferença, porque o entrevistador vai notar.
9. **Email único é case-sensitive no banco** (`V1:37-39`). A garantia depende do service sempre gravar e buscar em minúsculas. Alternativa mais forte: índice único em `lower(email)`.
10. **Senha do Postgres só vale na primeira criação do volume.** Mudou `POSTGRES_PASSWORD` no `.env` depois? O container ignora. É preciso `docker compose down -v`, que apaga os dados.
11. **Versão do Boot.**
    - O PortfolioSync está no Boot 4.1. O EventFlow está no 3.5, cujo suporte OSS terminou em meados de 2026 pelo calendário do spring.io (confirme em spring.io/projects/spring-boot#support).
    - Manter o 3.5 é defensável: o README diz "Spring Boot 3", a maioria das vagas usa 3.x, e ter os dois majors no portfólio é argumento.
    - Mas que seja uma escolha consciente. Migrar depois implica springdoc 3.x, artefatos do Testcontainers 2.x renomeados e Jackson 3.

---

## O que está bom

- **SQL fiel ao modelo.** Todas as 6 tabelas e todas as colunas do mermaid estão lá. As 3 uniques compostas e o `uk_users_email`/`uk_registrations_qr_token` também. `CHECK rating 1..5` e `CHECK reserved_seats <= capacity` conferem. Nada inventado fora das constraints extras citadas em A2.
- **Índices em FKs** sem duplicar o que a unique composta já cobre (`V1:156-157`, `:184`, `:216`). Detalhe que pouca gente júnior conhece.
- **Política de ON DELETE** coerente com "cancelar com status, não apagar" (RESTRICT no histórico). O comentário `V1:99-101` (o RESTRICT de reviews barra o cascade de sessions) está correto.
- **Configuração da aplicação:** `open-in-view: false`, `ddl-auto: validate`, `hibernate.jdbc.time_zone: UTC` e actuator expondo só o health. São as escolhas certas, e cada uma vem com o porquê comentado.
- **Dockerfile:** idêntico ao padrão documentado pelo Spring para Boot 3.3+ (`jarmode=tools extract --layers`). O `target/*.jar` pega só o jar reempacotado (o `.original` não casa com o glob). Também tem multi-stage, JRE no runtime, usuário não-root, ENTRYPOINT em exec form e imagens multi-arch (Apple Silicon ok).
- **Compose:** `depends_on: service_healthy` com `pg_isready`, profile `app` evitando duas APIs na 8080, `:?` falhando cedo sem `.env`, volume nomeado.
- **`.dockerignore`** não exclui nada que o build use (mvnw, `.mvn`, pom, src passam) e barra `.env`.
- **pom:** Flyway 10+ com o módulo `flyway-database-postgresql` separado (erro clássico evitado), driver como `runtime`, versões fora do BOM centralizadas em properties, wrapper 3.3.4 only-script (sem jar binário no repo).
- **Nível de complexidade explicável por um júnior.** O item mais avançado é a extração de layers, e o comentário explica.

---

## Perguntas de entrevista que esse setup permite responder

1. "Por que Flyway com `ddl-auto=validate` e não `ddl-auto=update`?" (schema versionado e revisável, migrations imutáveis por checksum, validate falha cedo se entidade e tabela divergirem)
2. "Como você garante que duas requisições simultâneas não pegam o último lugar?" (UPDATE condicional atômico e linhas afetadas; CHECK como rede de segurança; comparar com `SELECT ... FOR UPDATE` e com `@Version`/lock otimista)
3. "O que é open-in-view e por que você desligou?" (conexão presa até o fim da resposta, lazy loading escondendo N+1, DTOs montados dentro da transação)
4. "IDENTITY ou SEQUENCE no Hibernate?" (IDENTITY é simples, mas desativa o batch de INSERT do JDBC; GENERATED ALWAYS vs BIGSERIAL)
5. "Como sua imagem Docker é construída e por que roda como não-root?" (multi-stage, layers ordenadas por frequência de mudança para cache, JRE vs JDK, PID 1 e graceful shutdown, healthcheck do Postgres no compose)
