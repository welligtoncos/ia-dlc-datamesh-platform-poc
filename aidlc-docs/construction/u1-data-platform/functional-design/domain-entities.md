# Domain Entities — u1-data-platform

Unidade: Plataforma de Dados. Sem UI. Sem criação de identidade IAM.

## DataPlatform

Agregado raiz. Contém perímetro de armazenamento, catálogo, job da malha, governança LF e contrato de nomes. Um ciclo: provisionar / materializar dados (job) / consultar / destruir.

## Transaction

Mesmo conceito nas três camadas. Grain: uma transação (`id`).

| Atributo | Descrição |
|----------|-----------|
| `id` | Identificador da transação |
| `event_ts` | Instante do evento |
| `customer_id` | Cliente |
| `amount` | Valor |
| `currency` | Moeda (ex.: `BRL`) |
| `status` | Situação; valor canônico de recorte = `CONFIRMED` |
| `dt` | Partição `yyyy-mm-dd` derivada de `event_ts` (não é coluna de negócio extra no CSV; é a chave de partição do catálogo) |

`sor`: mesmo atributos em CSV. `sot` / `spec`: mesmo grain, Parquet. `spec` contém **subconjunto** (`status = CONFIRMED`).

## LayerCatalog

| Campo | Valor |
|-------|--------|
| Databases | `{prefix}-{env}-sor`, `{prefix}-{env}-sot`, `{prefix}-{env}-spec` |
| Tabela em cada um | `transactions` |
| Partições | Valores de `dt` **declarados no catálogo**, alinhados ao seed e ao job (job não cria partição nova) |

## SeedBatch

CSV versionado (~10–20 linhas) com mistura de `CONFIRMED` e outros status, `event_ts` caindo só nos `dt` já declarados.

## MeshJob

| Campo | Descrição |
|-------|-----------|
| Papel | Lê `sor.transactions`, grava `sot.transactions` (todas as linhas, Parquet), grava `spec.transactions` (só `CONFIRMED`) |
| Identidade | `glue_role_arn` (consumida; não criada) |
| Script | Publicado no prefixo `scripts/` da camada `sor` |

## GrantSet

Para cada location (três camadas + results) e para cada database/tabela `transactions`:

| Sujeito | Dados | Catálogo |
|---------|-------|----------|
| Glue (ARN existente) | R/W nas camadas (sem delete de objeto — contrato Projeto 1) | uso de database/tabela sem DROP de schema |
| Analytics (ARN existente) | Leitura nas camadas; R/W só em results | SELECT/DESCRIBE |
| Não-consumidor | Sem grant | Sem grant |

## OutputContract

| Campo | Cardinalidade |
|-------|----------------|
| nomes dos 4 buckets | 4 |
| nome do job | 1 |
| nome do workgroup | 1 |
| nomes dos 3 databases | 3 |
| role ARNs | 0 (não publicados) |

## RoleRef

ARN de IAM **role** da conta `082846230365`. Entrada: `glue_role_arn`, `analytics_role_arn`.
