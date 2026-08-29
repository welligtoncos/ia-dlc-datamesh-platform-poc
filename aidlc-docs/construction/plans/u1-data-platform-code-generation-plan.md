# Code Generation Plan — u1-data-platform

**Este plano é a única fonte da verdade para a Geração de Código.** Parte 2 executa só após aprovação explícita.

**Workspace root:** `D:\projetos-ia-aws\ia-dlc-datamesh-platform-poc`  
**Código:** raiz do repo (NUNCA `aidlc-docs/`). IaC: **não** usar `src/` genérico (override do padrão greenfield em `code-generation.md`; ver `unit-of-work.md`).  
**Unidade:** `u1-data-platform` — DataPlatform, um apply. **Não** é `u1-identity-iam`.  
**Histórias:** US-1 … US-7  
**Dependências:** Projeto 1 externo (roles já aplicadas). Nenhuma unidade interna.  
**DB / API HTTP / Frontend / Repository:** N/A (persistência = S3 + Glue catalog).

---

## Contexto

| Item | Valor |
|------|--------|
| Interfaces | vars (`glue_role_arn`, `analytics_role_arn`, prefix/env/nomes) → outputs de nomes da malha |
| Entidades | `transactions` nas 3 DBs; partição `dt` |
| Limite | Cria S3, catalog, job, Athena, LF. **Não** cria IAM |
| Contrato | `aidlc-docs/construction/shared-infrastructure.md` |

## Decisões travadas (execução)

| Tema | Valor |
|------|--------|
| Partições `dt` | `2026-08-01`, `2026-08-02` (2 valores; seed e `aws_glue_partition` alinhados) |
| Seed | `data/transactions.csv` (~12–16 linhas; mix `CONFIRMED` + outro status; `event_ts` só nesses `dt`) |
| Script | `scripts/mesh_job.py` → `s3://{sor}/scripts/mesh_job.py` |
| Job name | `{prefix}-{env}-mesh-job` → `datamesh-poc-dev-mesh-job` |
| Job | Glue 4.0, `glueetl`, 2 × `G.1X`, timeout 20 min; overwrite **S3** das partições `dt` já declaradas; **não** chama API de partição/schema; falha se `sor` vazio ou schema diverge; spec vazio = sucesso |
| LF settings | **Não** gerenciar `aws_lakeformation_data_lake_settings` (evita overwrite de admins). README: caller precisa ser Data Lake Admin |
| LF file | `lakeformation.tf` |
| Athena | `enforce_workgroup_configuration = true`; output no bucket results |
| ARN validation | `glue_role_arn` / `analytics_role_arn`: regex role + account `082846230365` |
| `example.tfvars` | Defaults do contrato **incluindo** os dois ARNs |
| Testes | `tests/verify.ps1` + `tests/checklist.md` (validate + passos US-4/5/7). Sem CI, sem Makefile |
| Sem | `aws_iam_role`, `aws_iam_policy`, `modules/`, crawler, EventBridge, VPC, log group, `src/` |

## Coerência catálogo / job / LF / IAM (ajuste)

Três camadas distintas; **não** há conflito.

| Camada | Onde | O que vale nesta POC |
|--------|------|----------------------|
| IAM (Projeto 1, Q1-X / BR-GLUE-CAT) | Não alterar | Glue **pode** `CreatePartition`/`UpdatePartition`; **não** cria/altera/apaga database, table, job, crawler |
| Comportamento do job (este repo, FD Q2-B / BR-SCHEMA-3) | Etapa 7 | Job **não usa** essa permissão de partição. Não cria schema nem partição em runtime |
| Catálogo IaC | Etapa 6 | `aws_glue_partition` declara `dt=2026-08-01` e `dt=2026-08-02` nas 3 tabelas **antes** do job |
| LF (este repo) | Etapa 8 | Dados R/W nas locations/tabelas; catálogo: uso (SELECT/DESCRIBE/INSERT de dados) **sem** ALTER/DROP/CREATE TABLE/DATABASE |

**O job não precisa registrar partição em runtime.** Escreve só nos prefixos S3 das `dt` já no catálogo (`s3://{sot\|spec}/transactions/dt={dt}/`). Sem `saveAsTable`, `insertInto` via metastore, `MSCK REPAIR` ou cliente Glue `create_partition`. Athena lê as partições que o Terraform já registrou.

A permissão IAM de partição do Projeto 1 fica **ociosa** neste desenho (headroom, não requisito). Não reabrir o Projeto 1. Se no futuro o job passar a registrar `dt` nova, aí sim haveria conflito com BR-SCHEMA-3 — fora deste plano.

---

## Rastreio de histórias

| ID | Implementada nas etapas | Status |
|----|-------------------------|--------|
| US-1 | 4 (S3), 5 (Athena) | [x] |
| US-2 | 6 (catalog + seed) | [x] |
| US-3 | 7 (job + script) | [x] |
| US-4 | 8 (LF) + 10 (checklist deny) | [x] |
| US-5 | 5, 10 (query / Não-escritor no README/tests) | [x] |
| US-6 | 3 (vars/example), 9 (outputs), 1 (gitignore) | [x] |
| US-7 | 4 (`force_destroy`), 11 (README destroy) | [x] |

---

## Etapas (Parte 2)

### Etapa 1 — Estrutura greenfield
- [x] Criar `.gitignore`: `.terraform/`, `*.tfstate*`, `*.tfvars` (não `example.tfvars`), `crash.log`, override files, `.terraform.tfstate.lock.info`
- [x] **Histórias:** US-6, US-7

### Etapa 2 — Bootstrap
- [x] `versions.tf`: terraform `>= 1.7.5`, aws `~> 5.0`
- [x] `provider.tf`: `region = var.aws_region`; default credential chain; default_tags `Project`, `Environment`, `ManagedBy=terraform`
- [x] `data.tf`: `aws_caller_identity.current`, `aws_region.current` se úteis
- [x] `locals.tf`: nomes `{prefix}-{env}-{layer}`; job name; tags; lista `dt_partitions`; account esperado `082846230365`
- [x] **Histórias:** US-6, RNF1

### Etapa 3 — Variáveis e exemplo
- [x] `variables.tf`: `project_prefix` (`datamesh-poc`), `environment` (`dev`), `aws_region` (`sa-east-1`), buckets, workgroup, `glue_role_arn`, `analytics_role_arn` com validation (ARN de role + account `082846230365`)
- [x] `example.tfvars`: contrato completo (nomes + ARNs). Não commitar `terraform.tfvars`
- [x] **Histórias:** US-6, BR-VAL, BR-NAME

### Etapa 4 — StorageAndQuery (S3)
- [x] `s3.tf`: 4 buckets STANDARD; BPA; versioning; SSE-S3; `force_destroy = true`; sem website/ACL pública
- [x] **Histórias:** US-1, US-7

### Etapa 5 — StorageAndQuery (Athena)
- [x] `athena.tf`: workgroup `{prefix}-{env}`; result location no bucket results; **enforce** workgroup config (cliente não aponta outro output)
- [x] **Histórias:** US-1, US-5

### Etapa 6 — CatalogSeed
- [x] `catalog.tf`: 3 databases; 3 tabelas `transactions` (colunas `id`, `event_ts`, `customer_id`, `amount`, `currency`, `status`; partição `dt`); CSV em `sor`, Parquet em `sot`/`spec`; `aws_glue_partition` para cada `dt` em cada tabela
- [x] `data/transactions.csv` + `aws_s3_object` na location `sor` (`transactions/dt=...`)
- [x] Sem crawler
- [x] **Histórias:** US-2

### Etapa 7 — GlueJob
- [x] `scripts/mesh_job.py`: lê CSV nos prefixos `sor` já declarados; valida colunas; overwrite Parquet **por path S3** em `sot`/`spec` (`.../transactions/dt={dt}/`); filter `CONFIRMED` → `spec`; fail se vazio/schema; spec vazio = 0
- [x] Job **não** cria/altera schema nem partição: sem `saveAsTable`, `insertInto` de metastore, `MSCK REPAIR`, sem API `CreatePartition`/`UpdatePartition` (FD Q2-B; IAM Q1-X do Projeto 1 permanece unused)
- [x] Job **não** deleta objetos
- [x] `glue.tf`: `aws_s3_object` do script em `{sor}/scripts/`; `aws_glue_job` role = `var.glue_role_arn`; 4.0; 2 × G.1X
- [x] Grep do repo: zero `aws_iam_role` / `aws_iam_policy`
- [x] **Histórias:** US-3

### Etapa 8 — LakeFormationGov
- [x] `lakeformation.tf`: register 4 locations; grants location + database + table
- [x] Glue: `DATA_LOCATION_ACCESS` nas camadas; na tabela/database: SELECT + INSERT (dados R/W). **Sem** ALTER, DROP, CREATE_TABLE, CREATE_DATABASE (alinha a “sem DROP de schema” + job que não registra partição)
- [x] Analytics: `DATA_LOCATION_ACCESS` camadas+results; SELECT/DESCRIBE; R/W só results; sem INSERT/DELETE/ALTER/DROP nas camadas
- [x] Sem grant LF de ALTER (não precisamos que o job atualize partição no metastore)
- [x] Sem `aws_lakeformation_data_lake_settings`
- [x] Sem IAM (a capability partitions-only continua só no Projeto 1; este stack não a exercita)
- [x] **Histórias:** US-4

### Etapa 9 — OutputContract
- [x] `outputs.tf`: 4 bucket names, job name, workgroup, 3 database names
- [x] **Não** output de `glue_role_arn` / `analytics_role_arn`
- [x] **Histórias:** US-6

### Etapa 10 — Testes (NFR VerifyScript)
- [x] `tests/verify.ps1`: `terraform fmt -check` / `validate` (após init)
- [x] `tests/checklist.md`: US-4 Não-consumidor; US-5 query + Não-escritor; US-7 destroy (roles permanecem)
- [x] **Histórias:** US-4, US-5, US-7
- [x] Camada API / repositório / frontend: N/A — skip

### Etapa 11 — Documentação e implantação
- [x] `README.md`: pré-req Projeto 1 + LF admin; copy `example.tfvars` → `terraform.tfvars`; init/fmt/validate/plan/apply **sem** `-var-file=`; start-job; query Athena; destroy isolado; US-4/5/7
- [x] Tentar `terraform init` para `.terraform.lock.hcl`. Se falhar (rede), documentar no summary
- [x] `aidlc-docs/construction/u1-data-platform/code/code-generation-summary.md`
- [x] **Histórias:** US-4, US-5, US-6, US-7

### Etapa 12 — Fechamento
- [x] Marcar etapas e histórias [x] neste plano
- [x] Atualizar `aidlc-state.md`

---

## Fora do plano

- Qualquer arquivo no Projeto 1
- `modules/`, `src/`, pasta `terraform/`
- IAM, Crawler, EventBridge, VPC, log group, Makefile, CI
- Extensões Security / Resiliency / PBT

## Contagem

12 etapas (API/repo/frontend N/A na 10). Arquivos principais na raiz: `.gitignore`, `versions.tf`, `provider.tf`, `data.tf`, `locals.tf`, `variables.tf`, `example.tfvars`, `s3.tf`, `athena.tf`, `catalog.tf`, `glue.tf`, `lakeformation.tf`, `outputs.tf`, `data/transactions.csv`, `scripts/mesh_job.py`, `README.md`, `tests/verify.ps1`, `tests/checklist.md`.
