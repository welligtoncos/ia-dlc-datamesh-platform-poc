# Business Rules — u1-data-platform

## BR-VAL — Entradas do Projeto 1 (Q8-C)

- **BR-VAL-1.** Provisionamento é inválido se `glue_role_arn` ou `analytics_role_arn` estiver vazio.
- **BR-VAL-2.** Cada um deve ser ARN de IAM **role** (`arn:aws:iam::<account>:role/...`).
- **BR-VAL-3.** O account-id de cada ARN deve ser `082846230365`.

## BR-NAME — Nomes (contrato)

- **BR-NAME-1.** Buckets default: `{prefix}-{env}-sor|sot|spec` e `{prefix}-{env}-athena-results`.
- **BR-NAME-2.** Workgroup default: `{prefix}-{env}`.
- **BR-NAME-3.** Databases: `{prefix}-{env}-sor|sot|spec`.
- **BR-NAME-4.** Tabela em todos os databases: `transactions` (Q5-B).

## BR-SCHEMA — Catálogo IaC (Q1-B, Q2-B)

- **BR-SCHEMA-1.** Colunas lógicas: `id`, `event_ts`, `customer_id`, `amount`, `currency`, `status`.
- **BR-SCHEMA-2.** Partição `dt` (`yyyy-mm-dd`) nas três camadas; valores listados no catálogo.
- **BR-SCHEMA-3.** O job **não** cria, altera nem apaga databases, tabelas, colunas ou partições.
- **BR-SCHEMA-4.** Sem crawler.

## BR-SEED — Origem (Q4-A)

- **BR-SEED-1.** Seed é CSV versionado no repositório (~10–20 linhas), publicado no apply na location de `sor.transactions` (prefixos de `dt` já declarados).
- **BR-SEED-2.** O seed inclui pelo menos uma linha `CONFIRMED` e pelo menos uma linha com outro `status`.
- **BR-SEED-3.** Todo `event_ts` do seed mapeia para um `dt` já declarado.

## BR-PIPE — Pipeline (Q3-A, Q6-C)

- **BR-PIPE-1.** `sor` → `sot`: lê CSV; valida colunas; grava **todas** as linhas válidas em Parquet em `sot`, nas partições `dt` correspondentes.
- **BR-PIPE-2.** `sot` → `spec`: recorte `status = CONFIRMED`; mesmo grain; Parquet nas mesmas chaves `dt`.
- **BR-PIPE-3.** Job **falha** se `sor` estiver vazio (nenhuma linha) ou se o schema do CSV divergir do catálogo.
- **BR-PIPE-4.** Job **falha** se não conseguir escrever `sot` ou `spec` (erro de persistência).
- **BR-PIPE-5.** Zero linhas em `spec` após o recorte **não** é falha (nenhum `CONFIRMED` é resultado válido).
- **BR-PIPE-6.** Job não apaga objetos nas camadas.

## BR-LF — Governança (Q7-A)

- **BR-LF-1.** Locations das três camadas e do results são registradas.
- **BR-LF-2.** Grants explícitos em **location + database + tabela** por camada.
- **BR-LF-3.** Glue: dados R/W nas camadas; sem DROP de schema.
- **BR-LF-4.** Analytics: leitura nas camadas e no catálogo; R/W só no results; sem INSERT/DELETE nas camadas.
- **BR-LF-5.** Sem grant → acesso negado (Não-consumidor; prova em Build and Test).

## BR-ATH — Consumo (US-5)

- **BR-ATH-1.** Consulta só no workgroup da POC; resultados só no bucket de results.
- **BR-ATH-2.** Analytics não escreve nas camadas (Não-escritor; Build and Test).

## BR-OUT — Contrato

- **BR-OUT-1.** Outputs: 4 buckets, job, workgroup, 3 databases.
- **BR-OUT-2.** Não publicar `glue_role_arn` / `analytics_role_arn` como output deste stack.

## BR-TIME — Isolamento

- **BR-TIME-1.** Destroy desta unidade não remove as roles do Projeto 1.
- **BR-TIME-2.** Nenhum módulo cria role ou policy IAM.
