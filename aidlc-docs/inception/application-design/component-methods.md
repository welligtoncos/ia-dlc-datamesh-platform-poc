# Component Methods — Plataforma Data Mesh (Projeto 2)

Assinaturas de **interface** (Q2-C). Schema, transformação e matriz de grants detalhados ficam no Design Funcional.

Dois níveis:
1. Operações do root / serviço `DataPlatform`
2. Entradas e saídas de cada componente

---

## DataPlatform (operações do root)

Não é componente (Q7-A). Operações do ciclo de vida Terraform:

| Operação | Entrada | Saída | Propósito |
|----------|---------|-------|-----------|
| `plan` | Variáveis da POC + ARNs das roles existentes | Plano de mudança | Preview sem aplicar |
| `apply` | Variáveis da POC (`glue_role_arn`, `analytics_role_arn` preenchidos) | Estado local + recursos da malha | Provisionar storage, catalog, job, Athena, LF e contrato |
| `output` | Estado aplicado | Nomes de buckets, job, workgroup, databases | Operação da POC (sem role ARNs) |
| `destroy` | Estado aplicado | Conta sem recursos **deste** projeto | US-7; roles do Projeto 1 permanecem |

Variáveis da POC (suporte): `project_prefix`, `environment`, `aws_region`, nomes dos 4 buckets, `athena_workgroup`, `glue_role_arn`, `analytics_role_arn`.

---

## StorageAndQuery

| Interface | Tipo | Descrição |
|-----------|------|-----------|
| `configure(prefix, environment, sor_bucket, sot_bucket, spec_bucket, athena_results_bucket, athena_workgroup)` | entrada | Naming do contrato |
| `layer_locations` | saída | Locations dos três buckets de camada |
| `results_location` | saída | Location do bucket de results |
| `workgroup_name` | saída | Workgroup com output enforce |

---

## CatalogSeed

| Interface | Tipo | Descrição |
|-----------|------|-----------|
| `configure(prefix, environment, layer_locations)` | entrada | Naming dos DBs e locations (depende de StorageAndQuery) |
| `publish_seed(sor_data_prefix)` | entrada/efeito no apply | CSV de transações no `sor` |
| `database_names` | saída | Três databases `{prefix}-{env}-{camada}` |
| `table_refs` | saída | Tabelas de transações (schema no código; detalhe no FD) |

O job **não** chama métodos de schema neste componente.

---

## GlueJob

| Interface | Tipo | Descrição |
|-----------|------|-----------|
| `configure(glue_role_arn, script_uri, table_refs, layer_locations)` | entrada | Role existente + script em `sor/scripts/` + perímetro de dados |
| `job_name` | saída | Nome do job da POC |

Sem operação `run` neste componente: quem dispara o job é a P1 (aceite US-3). Sem `create_role`.

---

## LakeFormationGov

| Interface | Tipo | Descrição |
|-----------|------|-----------|
| `configure(layer_locations, results_location, glue_role_arn, analytics_role_arn)` | entrada | Locations deste stack + ARNs **consumidos** |
| `register_and_grant()` | efeito no apply | Register + grants (sem IAM) |
| `lf_state` | saída | Locations registradas; grants Glue (RW dados) e Analytics (read) |

Sem `assert_nao_consumidor` aqui (Q6-A).

---

## OutputContract

| Interface | Tipo | Descrição |
|-----------|------|-----------|
| `bind(layer_bucket_names, results_bucket, workgroup_name, job_name, database_names)` | entrada | Nomes produzidos pelos outros componentes |
| `bucket_names` | saída | Os quatro buckets |
| `job_name` | saída | Pass-through |
| `workgroup_name` | saída | Pass-through |
| `database_names` | saída | Os três databases |

**Não** há `glue_role_arn` / `analytics_role_arn` neste contrato (Q5-A / RF8).

---

## Fora deste documento

- Colunas da tabela de transações e regra CSV→Parquet→recorte → Design Funcional
- Grants LF ação a ação → Design Funcional
- Query Athena, Não-consumidor, Não-escritor, destroy isolado → Build and Test (Q6-A)
