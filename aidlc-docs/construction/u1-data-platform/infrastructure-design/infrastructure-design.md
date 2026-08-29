# Infrastructure Design — u1-data-platform

Unidade: plataforma de dados da malha (POC). **Não cria** IAM. Consome roles do Projeto 1.

## Provedor e ambiente (Q1-A)

| Item | Escolha |
|------|---------|
| Cloud | AWS comercial |
| Conta | `082846230365` (única) |
| Região | `var.aws_region` default `sa-east-1` |
| Auth provider | Default credential chain (`AWS_PROFILE` / env). Sem `var.aws_profile` obrigatória |
| Terraform | `>= 1.7.5`, `hashicorp/aws ~> 5.0`, lockfile commitado |
| Backend | Local (cópia manual opcional do state) |
| Tags | `Project`, `Environment`, `ManagedBy=terraform` em recursos que aceitam tags |

## Mapeamento lógico → AWS

| Lógico (AD / NFR) | AWS / artefato | Arquivo no root |
|-------------------|----------------|-----------------|
| StorageAndQuery | 4 × `aws_s3_bucket` (+ BPA, versioning, SSE-S3, `force_destroy`) + `aws_athena_workgroup` | `s3.tf`, `athena.tf` |
| CatalogSeed | 3 × `aws_glue_catalog_database` + 3 × `aws_glue_catalog_table` (`transactions`) + partições `dt` + `aws_s3_object` do seed | `catalog.tf` |
| GlueJob | `aws_s3_object` do script em `sor/scripts/` + `aws_glue_job` (4.0, Spark Python, 2 × `G.1X`, `role_arn` = `glue_role_arn`) | `glue.tf`, `scripts/` |
| LakeFormationGov | `aws_lakeformation_resource` (4 locations) + `aws_lakeformation_permissions` (location + database + table) | `lakeformation.tf` (Q8-A) |
| OutputContract | `output` blocks: 4 buckets, job, workgroup, 3 databases. Sem role ARNs | `outputs.tf` |
| Bootstrap | versions, provider, variables, validações BR-VAL | `versions.tf`, `provider.tf`, `variables.tf` |
| GitIgnore / ExampleTfvars / Lockfile / Readme / VerifyScript | arquivos no repo | `.gitignore`, `example.tfvars`, `.terraform.lock.hcl`, `README.md`, `tests/` |

## Compute (Q2-A)

Só o Glue Job desta unidade.

| Item | Valor |
|------|-------|
| Serviço | `aws_glue_job` |
| Glue version | `4.0` |
| Command | `glueetl` (Spark + Python) |
| Workers | 2 × `G.1X` |
| Role | `var.glue_role_arn` (existente; não criada) |
| Nome default | `{prefix}-{env}-mesh-job` → `datamesh-poc-dev-mesh-job` |
| Disparo | Manual (P1 / CLI). Sem schedule neste stack |

Sem EC2, Lambda, ECS, instance profile, Glue Python Shell, Crawler.

## Armazenamento e catálogo (Q3-A)

### Buckets (classe STANDARD)

| Nome default | Uso | `force_destroy` |
|--------------|-----|-----------------|
| `datamesh-poc-dev-sor` | CSV seed + script `scripts/` | Sim |
| `datamesh-poc-dev-sot` | Parquet (todas as linhas) | Sim |
| `datamesh-poc-dev-spec` | Parquet (`status = CONFIRMED`) | Sim |
| `datamesh-poc-dev-athena-results` | Resultados Athena | Sim |

Em todos: Block Public Access completo, versioning, SSE-S3, sem website, sem ACL pública. Sem lifecycle extra, sem Object Lock, sem INTELLIGENT_TIERING.

### Catálogo Glue

| Recurso | Nome default |
|---------|--------------|
| Databases | `datamesh-poc-dev-sor`, `datamesh-poc-dev-sot`, `datamesh-poc-dev-spec` |
| Tabela (3×) | `transactions` |
| Partição | `dt` (`yyyy-mm-dd`), valores **declarados no IaC** |
| Formato | CSV em `sor`; Parquet em `sot` / `spec` |

Seed CSV versionado no repo (~10–20 linhas) publicado no apply na location de `sor.transactions`. Job não cria/altera schema nem partições.

### Athena

| Recurso | Nome default |
|---------|--------------|
| Workgroup | `datamesh-poc-dev` |
| Output | `s3://datamesh-poc-dev-athena-results/` |

### Lake Formation (`lakeformation.tf`)

- Registrar locations: três camadas + results.
- Grants explícitos em **location + database + tabela** por camada (BR-LF).
- Glue (`glue_role_arn`): dados R/W nas camadas; sem DROP de schema.
- Analytics (`analytics_role_arn`): leitura nas camadas; R/W só no results; sem INSERT/DELETE nas camadas.
- Sem grant → deny (Não-consumidor).

## Mensageria (Q4-A)

Nenhum SQS, SNS, EventBridge, Kinesis. Job disparado na mão.

## Rede (Q5-A)

Sem VPC, security group, NLB, API Gateway ou VPC endpoint. Glue, Athena, S3 e Lake Formation pela API pública da AWS.

## Monitoramento (Q6-A)

Sem dashboards, alarmes ou `aws_cloudwatch_log_group` neste stack. Logs do Glue no prefixo nativo `/aws-glue/*` (grupo criado pelo serviço). A role do Projeto 1 já autoriza `logs:*` nesse prefixo.

## Identidade (não provisionar)

| Recurso | Nesta unidade |
|---------|---------------|
| `aws_iam_role` | Proibido |
| `aws_iam_policy` | Proibido |
| `access_role_arn` | Não usado (`null` no Projeto 1) |

Entradas validadas (BR-VAL): `glue_role_arn` e `analytics_role_arn` — ARN de role, account `082846230365`.

Defaults do contrato:

```
arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role
arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role
```

## Outputs

| Output | Origem |
|--------|--------|
| 4 bucket names | StorageAndQuery |
| job name | GlueJob |
| workgroup name | StorageAndQuery |
| 3 database names | CatalogSeed |
| role ARNs | **não publicar** |

## Infraestrutura compartilhada (Q7-A)

Contrato consumidor em `aidlc-docs/construction/shared-infrastructure.md` (este repo). Espelha nomes/ARNs do Projeto 1 para anti-drift. Não edita o Projeto 1.

## Não provisionar nesta unidade

EC2, Lambda, ECS, instance profile, IAM role/policy, SQS/SNS/EventBridge, VPC/SG/endpoint, CloudWatch dashboard/alarm/log group dedicado, Glue Crawler, Glue Python Shell, KMS CMK.

## Extensões

Security Baseline, Resiliency Baseline e PBT: **N/A** (desabilitadas).
