# Requirements — Plataforma Data Mesh (POC) — Projeto 2

## Intent Analysis Summary

| Campo | Valor |
|-------|-------|
| Solicitação do usuário | Inception AI-DLC a partir do PRD da plataforma de dados; não recriar IAM |
| Tipo de solicitação | Novo projeto (greenfield IaC) |
| Estimativa de escopo | Múltiplos componentes (S3, Glue catalog, Glue Job, Athena, Lake Formation mínimo) |
| Estimativa de complexidade | Moderada |
| Profundidade | Padrão |
| Fonte | `prd-source.md` (PRD 1.0 POC) + respostas em `requirement-verification-questions.md` |

---

## 1. Visão

Provisionar, via Terraform, a **plataforma de dados** de uma malha pessoal em **uma única conta AWS** (camadas `sor` / `sot` / `spec`). Este repositório é o **Projeto 2**. Consome as IAM roles já criadas pelo **Projeto 1** e **não cria** `aws_iam_role` nem `aws_iam_policy`.

**Objetivos**
- **O1.** Malha (S3 + catálogo Glue + Athena) reproduzível via IaC.
- **O2.** Glue Job assume `glue_role_arn` (variável; role não pertence a este stack).
- **O3.** Athena só no workgroup da POC; resultados só no bucket de results.
- **O4.** `apply` / `destroy` limpos da plataforma, sem tocar IAM do Projeto 1.

**Não-objetivos**
- Recriar roles/policies IAM
- Multi-conta, SSO, CI/CD, VPC obrigatória, ambientes hom/prod
- Role de Acesso (`access_role_arn` permanece `null` no Projeto 1)
- Módulo corporativo Itaú
- Glue Crawler
- Federação, ECS, EventBridge
- CMK / SSE-KMS (exigiria reabrir o Projeto 1)

---

## 2. Personas

- **P1 Engenheiro de dados:** aplica o Terraform deste repo e o do Projeto 1; sobe seed automaticamente no apply.
- **P2 Analista/BI:** assume `analytics_role_arn` e consulta Athena; não edita IaC; não escreve nas camadas.
- **Glue Job (sistema):** assume `glue_role_arn` e executa `sor` → `sot` → `spec`.

---

## 3. Decisões fechadas (esclarecimentos)

| Tema | Decisão |
|------|---------|
| Fluxo do job | `sor` → `sot` → `spec` (CSV → Parquet → recorte/agregação simples) |
| Crawler | Não criar; schema e partições só via Terraform |
| Lake Formation | Mínimo: registrar locations S3 + grants às roles existentes (sem IAM neste repo) |
| Databases Glue | Um por camada, derivados de `project_prefix` + `environment` + camada |
| Dataset | Uma tabela de exemplo (transações) com schema fixo + seed CSV no `sor` no apply |
| Script do job | `.py` no repo, publicado em `s3://{sor_bucket}/scripts/` via `aws_s3_object` |
| Estrutura Terraform | Arquivos por domínio no root (`s3.tf`, `glue.tf`, `athena.tf`, `catalog.tf`) |
| Criptografia | SSE-S3 (AES256) nos 4 buckets |
| S3 | Block Public Access + versioning em todos |
| Extensões | Security Baseline: **Não**; Resiliency: **Não**; PBT: **Não** |

### Contrato com o Projeto 1 (não negociável)

| Item | Valor |
|------|-------|
| Conta | `082846230365` |
| Região default | `sa-east-1` (variável `aws_region`) |
| `project_prefix` | `datamesh-poc` |
| `environment` | `dev` |
| Camadas | `sor`, `sot`, `spec` (nunca bronze/silver/gold) |
| `sor_bucket` | `datamesh-poc-dev-sor` |
| `sot_bucket` | `datamesh-poc-dev-sot` |
| `spec_bucket` | `datamesh-poc-dev-spec` |
| `athena_results_bucket` | `datamesh-poc-dev-athena-results` |
| `athena_workgroup` | `datamesh-poc-dev` |
| `glue_role_arn` | `arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role` |
| `analytics_role_arn` | `arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role` |
| `access_role_arn` | `null` (não usado neste repo) |

---

## 4. Requisitos Funcionais

### RF1 — Buckets das camadas e de resultados

O sistema deve criar exatamente quatro buckets S3, com os nomes do contrato (deriváveis de `project_prefix` + `environment` + sufixo, porém os defaults **devem** coincidir com o Projeto 1):

- `sor_bucket`, `sot_bucket`, `spec_bucket`, `athena_results_bucket`

Cada bucket deve ter:

- Block Public Access em todas as quatro flags
- Versioning habilitado
- Criptografia default SSE-S3 (AES256)
- Tags mínimas: `Project`, `Environment`, `ManagedBy=terraform`

### RF2 — Workgroup Athena

O sistema deve criar o workgroup `athena_workgroup` (`datamesh-poc-dev` no default) com:

- Output location fixa em `s3://{athena_results_bucket}/`
- Enforce workgroup configuration (cliente não aponta outro bucket de resultados)
- Sem criar IAM

### RF3 — Catálogo Glue (IaC-owned)

O sistema deve criar, via Terraform (não via job nem crawler):

- Três databases: `{prefix}-{env}-sor`, `{prefix}-{env}-sot`, `{prefix}-{env}-spec`
- Tabelas da POC de transações em cada database, com schema versionado no código
- Location de cada tabela no bucket da camada correspondente
- Partições, se existirem, declaradas no Terraform

O Glue Job **não** é dono do schema: não cria/atualiza databases, tabelas ou colunas.

### RF4 — Seed no `sor`

No `apply`, o sistema deve publicar um CSV pequeno de exemplo (transações) no prefixo de dados do bucket `sor`, alinhado à location da tabela `sor`.

### RF5 — Glue Job da malha

O sistema deve criar um Glue Job de POC que:

- Usa `role_arn = var.glue_role_arn` (não cria a role)
- Tem o script versionado no repo e publicado em `s3://{sor_bucket}/scripts/`
- Lê o seed/CSV em `sor`, grava Parquet em `sot`, grava recorte/agregação simples em `spec`
- Não deleta objetos nas camadas
- Não cria crawler

### RF6 — Lake Formation mínimo

O sistema deve, sem criar IAM:

- Registrar as locations S3 das quatro buckets (ou dos prefixos das tabelas + results) no Lake Formation
- Conceder às roles existentes:
  - **Glue:** `DATA_LOCATION_ACCESS` nas camadas; permissões de database/tabela compatíveis com execução (SELECT/DESCRIBE + escrita de dados nas camadas; sem DROP de schema)
  - **Analytics:** `DATA_LOCATION_ACCESS` nas camadas e no bucket de results; SELECT/DESCRIBE no catálogo; sem INSERT/DELETE nas camadas
- O principal que executa o `apply` deve ser Data Lake Admin (ou equivalente) nesta conta, para registrar locations e gravar o seed

### RF7 — Consumo pelo analista

Após o apply (e a execução do job), um principal que assume `analytics_role_arn` deve conseguir:

- `StartQueryExecution` (e acompanhamento) **somente** no workgroup da POC
- Ler dados das três camadas via Athena
- Escrever resultados **somente** em `athena_results_bucket`
- Ter escrita nas camadas `sor`/`sot`/`spec` **negada**

### RF8 — Contrato de variáveis e outputs

**Variáveis de entrada (obrigatórias no apply via `terraform.tfvars`, com defaults documentados em `example.tfvars`):**

- `glue_role_arn`, `analytics_role_arn`
- `project_prefix`, `environment`, `aws_region`
- Nomes dos 4 buckets e do workgroup (defaults = contrato)

**Outputs deste stack (não reexportar roles como se fossem criadas aqui):**

- Nomes dos 4 buckets
- Nome do Glue Job
- Nome do workgroup
- Nomes dos 3 databases Glue

Não emitir `glue_role_arn` / `analytics_role_arn` como outputs de recurso deste projeto.

### RF9 — Isolamento de destroy

`terraform destroy` deste repo remove apenas recursos deste estado (S3, Glue job/catalog, Athena workgroup, registros/grants LF criados aqui). Não remove roles/policies do Projeto 1.

---

## 5. Requisitos Não Funcionais

- **RNF1.** Terraform `>= 1.7.5`; AWS Provider `~> 5.0`.
- **RNF2.** Nenhum recurso deprecated.
- **RNF3.** Nenhum recurso `aws_iam_role` ou `aws_iam_policy` neste repositório.
- **RNF4.** Segredos e `terraform.tfvars` reais não versionados. `example.tfvars` pode documentar os ARNs do contrato da POC; `*.tfvars` e state no `.gitignore`.
- **RNF5.** Nomes parametrizados por `project_prefix` e `environment`; defaults iguais ao contrato do Projeto 1.
- **RNF6.** `terraform apply` e `terraform destroy` idempotentes e limpos (sem recursos órfãos deste projeto).
- **RNF7.** State local; arquivo de state e backups não commitados.
- **RNF8.** Tags mínimas: `Project`, `Environment`, `ManagedBy=terraform`.
- **RNF9.** PowerShell: `terraform plan` / `terraform apply` **sem** `-var-file=` (`terraform.tfvars` automático no diretório do root).
- **RNF10.** Workgroup Athena com enforce da output location (O3).

---

## 6. Modelo lógico da plataforma

### Diagrama (Mermaid)

```mermaid
flowchart TD
    Eng["Engenheiro"]
    Analyst["Analista"]
    TF["Terraform Projeto 2"]
    P1["Projeto 1 roles"]
    S3["Buckets sor sot spec results"]
    Catalog["Glue Catalog IaC"]
    Job["Glue Job"]
    WG["Athena Workgroup"]
    LF["Lake Formation grants"]

    Eng --> TF
    TF --> S3
    TF --> Catalog
    TF --> Job
    TF --> WG
    TF --> LF
    P1 -->|glue_role_arn| Job
    P1 -->|analytics_role_arn| Analyst
    LF --> P1
    Job -->|sor to sot to spec| S3
    Analyst --> WG
    WG --> Catalog
    WG -->|results| S3
```

### Alternativa em texto

```
Engenheiro
    |
    v
Terraform Projeto 2 (s3.tf, catalog.tf, glue.tf, athena.tf)
    |
    +--> 4 buckets SSE-S3 + BPA + versioning
    +--> 3 databases Glue + tabelas (schema IaC)
    +--> seed CSV em sor
    +--> Glue Job (script em sor/scripts; role = var)
    +--> Athena workgroup (output = athena-results)
    +--> LF: register locations + grants nas roles do Projeto 1
              |
              +--> glue_role      (assume -- glue.amazonaws.com)
              |         |
              |         +--> R/W camadas (sem delete de objetos)
              |         +--> Get catalog + particoes
              |
              +--> analytics_role (assume -- principal do analista)
                        |
                        +--> Read camadas
                        +--> Athena so neste workgroup
                        +--> R/W so em athena-results
```

---

## 7. Premissas e restrições

- Conta AWS pessoal `082846230365` com acesso administrativo para o `apply`.
- Projeto 1 já aplicado na mesma conta/região, com policies apontando para os nomes deste contrato.
- A role Glue **não** cria schema; o apply usa as credenciais do engenheiro para catalog/LF/S3 seed.
- A role Glue **não** tem `s3:DeleteObject` nas camadas (contrato Projeto 1).
- A role Glue **não** tem `kms:Decrypt` em CMK; por isso SSE-S3.
- Sem crawler: o job escreve nos paths das locations/partições já declaradas.
- Sem VPC obrigatória; job Glue na rede default da conta (ou conforme default do serviço).
- Ambiente único `dev`.
- `access_role_arn` não é consumido.

---

## 8. Dependências

- **Entrada:** Projeto 1 — `glue_role_arn` e `analytics_role_arn` já existentes.
- **Saída:** nenhuma (último projeto da sequência). Consumidores = Glue Job e Analista, não um Projeto 3.

---

## 9. Critérios de aceite

- `terraform apply` conclui sem criar IAM.
- Os 4 buckets e o workgroup existem com os nomes do contrato.
- Os 3 databases e as tabelas existem no catálogo, criados pelo Terraform.
- Seed CSV está em `sor`; script do job está em `sor/scripts/`.
- Glue Job usa `glue_role_arn` e, ao ser executado, materializa dados em `sot` e `spec`.
- Analista com a role Analytics executa query no workgroup e lê as camadas; escrita nas camadas é negada.
- Resultados Athena caem apenas em `datamesh-poc-dev-athena-results`.
- Locations registradas no LF e grants presentes nas duas roles.
- `terraform output` lista buckets, job, workgroup e databases — sem ARNs de role como recursos deste stack.
- `terraform destroy` remove só recursos deste estado; roles do Projeto 1 permanecem.
- State e `terraform.tfvars` reais não estão no git.

---

## 10. Riscos

| Risco | Impacto | Mitigação |
|-------|---------|-----------|
| Nome de recurso diferente do Projeto 1 | IAM não casa com S3/Athena | Defaults iguais ao contrato; não improvisar bronze/silver/gold |
| Registrar LF sem grants | Glue/Athena perdem acesso S3 | RF6: register + grants na mesma apply |
| Apply sem Data Lake Admin | Falha ao registrar LF ou gravar seed | Premissa: principal do apply é LF admin |
| Job tenta alterar schema | Drift vs IaC | Job só lê/escreve dados; catalog só no Terraform |
| Crawler “para ajudar” | Schema deixa de ser IaC-owned | RF5: sem crawler |
| SSE-KMS sem update no Projeto 1 | AccessDenied no job/Athena | RF1: SSE-S3 |
| Output de role_arn neste stack | Destroys/leituras confundem dono do IAM | RF8: não reexportar roles |
| Destroy deste repo apagar roles | Quebra Projeto 1 | Nenhum recurso IAM neste estado |
| Bucket com objetos (versioning) bloqueia destroy | Destroy sujo | Documentar empty/force-destroy de forma explícita no design (sem apagar IAM) |

---

## 11. Conformidade com extensões

| Extensão | Status | Justificativa |
|----------|--------|---------------|
| Security Baseline | N/A (desabilitada) | Opt-out Q10; menor privilégio permanece via contrato IAM do Projeto 1 + BPA + sem IAM neste repo |
| Resiliency Baseline | N/A (desabilitada) | Opt-out Q11; POC sem alvos de disponibilidade |
| Property-Based Testing | N/A (desabilitada) | Opt-out Q12; IaC declarativo + job simples |

---

## 12. Rastreabilidade PRD → requisitos

| PRD | Requisito |
|-----|-----------|
| RF1 | RF1, RF2 |
| RF2 | RF5 (fluxo Q1-C) |
| RF3 | RF3, RF4 |
| RF4 | RF7 |
| RF5 | RF9 |
| O2, O3, O4 | RF5, RF2/RNF10, RF9 |
| Contrato nomes/ARNs | Seção 3 + RF8 |
| Q1-C | RF5 |
| Q2-A | RF3, RF5 |
| Q3-B | RF6 |
| Q4-C | RF3 |
| Q5-A | RF3, RF4 |
| Q6-A | RF5 |
| Q7-A | RNF estrutura (Seção 3) |
| Q8-A | RF1 |
| Q9-A | RF1 |
| Q10–Q12 | Seção 11 |
