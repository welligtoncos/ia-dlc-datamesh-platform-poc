# PRD — Projeto 2: Plataforma Data Mesh (POC)

| Campo | Valor |
|-------|-------|
| Produto | Malha de dados pessoal em uma conta AWS (camadas sor / sot / spec), consumindo as roles IAM já provisionadas |
| Versão | 1.0 (POC) |
| Autor | — |
| Status | Fonte (texto do usuário; requisitos formais em `requirements.md` após esclarecimentos) |
| Ordem de entrega | **2 de 2** (depende do Projeto 1) |
| Repositório | `ia-dlc-datamesh-platform-poc` |
| Identidade | Já existe no Projeto 1 (`ia-dlc-infra-role-datamesh-poc`) — **não recriar IAM** |

---

## 1. Resumo Executivo

Provisionar via Terraform a plataforma de dados da POC: buckets das camadas, bucket de
resultados Athena, workgroup Athena, catálogo Glue (schema IaC-owned) e Glue Job/Crawler.
Jobs assumem a execution role já criada. Analista consulta via Athena assumindo a role
Analytics já criada. **Não criar IAM roles/policies neste repo.**

---

## 2. Contexto e Problema

O Projeto 1 (`ia-dlc-infra-role-datamesh-poc`) já aplicou:

- `glue_role_arn` = `arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role`
- `analytics_role_arn` = `arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role`
- `access_role_arn` = `null` (sem Access role nesta POC)

Policies do Projeto 1 já referenciam os nomes abaixo. Este projeto **DEVE** criar recursos
com esses nomes exatos (mesma conta, mesma região). Destroy deste repo **NÃO** deve apagar
as roles. Destroy do Projeto 1 **NÃO** deve apagar buckets.

---

## 3. Objetivos e Metas

- **O1.** Criar a malha (S3 + Glue catalog + Athena) reproduzível via IaC.
- **O2.** Job Glue usa `glue_role_arn` (variável; não criar a role).
- **O3.** Athena no workgroup da POC; resultados só no bucket de results.
- **O4.** `apply`/`destroy` limpos da plataforma, sem tocar IAM do Projeto 1.

**Não-objetivos:**

- Recriar roles/policies IAM
- Multi-conta, SSO, CI/CD, VPC obrigatória, ambientes hom/prod
- Role de Acesso
- Módulo corporativo Itaú

---

## 4. Escopo

**Dentro do escopo:**

- Buckets S3: sor, sot, spec, athena-results
- Workgroup Athena
- Databases/tables Glue (schema versionado; Glue job não é dono do schema)
- Glue Job (e crawler se necessário) apontando para `glue_role_arn`
- Lake Formation só se for o mínimo para a POC funcionar com as roles existentes
  (elas já têm `lakeformation:GetDataAccess`)
- Outputs úteis (bucket names, job name, workgroup) — sem reexportar as roles como se
  fossem deste stack

**Fora do escopo:**

- `aws_iam_role` / `aws_iam_policy`
- Federação, ECS, EventBridge

---

## 5. Contrato obrigatório com o Projeto 1 (não negociar na inception)

- Conta: `082846230365`
- Região: `sa-east-1`
- `project_prefix`: `datamesh-poc`
- `environment`: `dev`
- Camadas: `sor`, `sot`, `spec` (NÃO bronze/silver/gold)
- `sor_bucket` = `datamesh-poc-dev-sor`
- `sot_bucket` = `datamesh-poc-dev-sot`
- `spec_bucket` = `datamesh-poc-dev-spec`
- `athena_results_bucket` = `datamesh-poc-dev-athena-results`
- `athena_workgroup` = `datamesh-poc-dev`
- Variáveis de entrada: `glue_role_arn`, `analytics_role_arn` (ARNs acima como default
  de `example.tfvars`, sem commitar tfvars reais)
- Glue: R/W/list nas camadas, sem delete; catálogo Get + partições (schema é IaC deste repo)
- Analytics: list/read nas camadas; R/W só no bucket de resultados; Athena só neste workgroup
- Terraform `>= 1.7.5`, AWS provider `~> 5.0`, state local, `.gitignore` de `*.tfvars` e state
- PowerShell: `terraform plan`/`apply` SEM `-var-file=` (`terraform.tfvars` automático)

---

## 6. Personas / Stakeholders

- **P1 Engenheiro:** aplica este Terraform e o do Projeto 1
- **P2 Analista:** assume `analytics_role_arn` e consulta Athena (não edita IaC)
- **Glue Job:** ator de sistema; assume `glue_role_arn`

---

## 7. Requisitos Funcionais Mínimos

- **RF1.** Criar os 4 buckets e o workgroup com os nomes do contrato.
- **RF2.** Glue Job de POC usa `glue_role_arn` e escreve no fluxo sor → sot e/ou spec
  (definir no design; simples).
- **RF3.** Catálogo Glue criado por Terraform, não pelo job.
- **RF4.** Analista com a role Analytics consegue `StartQueryExecution` no workgroup e
  ler as camadas; não escreve nas camadas.
- **RF5.** `terraform destroy` remove só recursos deste repo.

---

## 8. Extensões AI-DLC

Security Baseline, Resiliency Baseline e PBT: **desabilitadas** (igual Projeto 1),
salvo se o usuário ativar no opt-in das perguntas de requisitos.

---

## 9. Entrega da inception

Workflow AI-DLC completo da inception (workspace detection, requirements, perguntas no
formato do guia, user stories se agregarem valor, workflow planning, application design,
units). Este arquivo é o **prd-source**. Brownfield só se já houver código; senão greenfield.
