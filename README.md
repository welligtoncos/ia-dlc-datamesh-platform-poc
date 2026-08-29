# Plataforma Data Mesh (POC) — Projeto 2

## O que é isto

Uma **prova de conceito de Data Mesh** numa única conta AWS. O objetivo não é ter dados úteis —
é provar que dá para **servir dados em camadas com governança de acesso**: quem tem permissão lê,
quem não tem é **bloqueado pelo Lake Formation** (não só pelo IAM).

Isto é a metade **plataforma** da solução. A outra metade (identidade) vive no **Projeto 1**
(`ia-dlc-infra-role-datamesh-poc`). Os dois juntos formam o mesh; separados, não funcionam.

| | Projeto 1 (identidade) | Projeto 2 (este — plataforma) |
|---|---|---|
| Cria | Roles e policies IAM | Buckets, catálogo, job, Athena, grants LF |
| Responde | "quem pode assumir o quê" | "onde o dado mora e quem pode lê-lo" |
| **Não** cria | Buckets, dados, LF | IAM (nenhum `aws_iam_role`) |
| Consome | — | Os ARNs das roles do Projeto 1 |

Conta `082846230365`, região `sa-east-1`. Camadas: `sor` / `sot` / `spec` (nunca bronze/silver/gold).

## Como funciona (o fluxo do dado)

```
PRODUTOR                 PLATAFORMA (este repo)          CONSUMIDOR
                                                          (Analista)
 CSV no sor  ──job──▶  [SOT: tudo]  ──job──▶  [SPEC: recorte]  ◀── Athena SELECT
                            catálogo Glue + S3                     (assume analytics-role)
                                   ▲
                                   │  GOVERNANÇA: Lake Formation
                                   │  "esse principal tem grant nesta tabela?"
                                   │  sim → lê   |   não → negado
```

- **SOR** (Source of Record) — dado cru, como chegou (CSV).
- **SOT** (Source of Truth) — dado tratado, todas as linhas, em Parquet.
- **SPEC** (Specialization) — recorte pronto para consumo (`transactions` = `CONFIRMED`; `customers` = `ACTIVE`).

## Quem é quem (papéis)

| Papel | Quem, nesta POC | O que faz |
|-------|-----------------|-----------|
| **Engenheiro / Admin** | `yasmin-eng` (Data Lake Admin) | `apply`/`destroy`, roda o job, gerencia governança LF |
| **Produtor** | Projeto 1 + Glue Job | Põe o CSV no `sor` e materializa `sot`/`spec` |
| **Governança** | Data Lake Admin | Registra locations e concede grants LF às roles |
| **Consumidor (Analista)** | User listado em `analytics_principal_arns` (Projeto 1) | **Assume** a `analytics-role` e consulta via Athena — só leitura |
| **Não-consumidor** (teste) | `datamesh-poc-lf-deny` | Tem IAM de consulta mas **nenhum** grant LF — deve tomar deny |

> **O admin não testa consumo.** Ser Data Lake Admin **não** dá leitura de dados — para consultar,
> assuma a `analytics-role`. Consultar como admin não valida a governança.

## As duas travas de acesso (o que faz ser "governado")

Todo acesso ao dado passa por **dois porteiros em sequência**, e ambos precisam dizer sim:

1. **IAM** (Projeto 1) — "você pode *chamar* a API do Athena/Glue/S3?"
2. **Lake Formation** (este repo) — "você tem *grant* nesta tabela específica?"

É a segunda trava que diferencia um mesh de um data lake comum: mesmo quem tem acesso ao S3 não lê
o dado sem grant LF. Por isso a conta precisa estar em modo **deny-por-padrão** (ver pré-req 4).

---

## Pré-requisitos

1. **Projeto 1 já aplicado** (mesmos nomes/conta/região) — as roles precisam existir antes.
2. Terraform `>= 1.7.5`.
3. Credenciais AWS na default chain (`AWS_PROFILE` / env). Sem variável `aws_profile`.
4. **Configurar o Lake Formation da conta** (uma vez, manual — este stack **não** gerencia settings):
   - registrar o principal do apply como **Data Lake Admin**;
   - **remover `IAM_ALLOWED_PRINCIPALS`** dos `CreateDatabase/CreateTableDefaultPermissions`
     — senão a governança fica desligada e o teste de deny não prova nada.

```powershell
   # settings.json (nao commitar; troque <voce> pelo seu user/role):
   # {"DataLakeAdmins":[{"DataLakePrincipalIdentifier":"arn:aws:iam::082846230365:user/<voce>"}],
   #  "CreateDatabaseDefaultPermissions":[],"CreateTableDefaultPermissions":[]}
   aws lakeformation put-data-lake-settings --region sa-east-1 --data-lake-settings file://settings.json
   aws lakeformation get-data-lake-settings --region sa-east-1   # confirmar admin + defaults vazios
```

## Contrato (defaults)

| Recurso | Nome |
|---------|------|
| Buckets | `datamesh-poc-dev-sor`, `-sot`, `-spec`, `-athena-results` |
| Workgroup | `datamesh-poc-dev` |
| Databases | `datamesh-poc-dev-sor`, `-sot`, `-spec` |
| Tabelas | `transactions`, `customers` (partição `dt` = `2026-08-01`, `2026-08-02`) |
| Job | `datamesh-poc-dev-mesh-job` |
| Glue role | `arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role` |
| Analytics role | `arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role` |

Detalhe do contrato entre projetos: `aidlc-docs/construction/shared-infrastructure.md`.

---

## Rotina de uma sessão (o caminho feliz)

```powershell
# 1. Projeto 1 aplicado? roles existem?
aws iam get-role --role-name datamesh-poc-dev-analytics-role --query "Role.Arn"

# 2. Lake Formation pronto? (admin + defaults vazios — pre-req 4)
aws lakeformation get-data-lake-settings --region sa-east-1

# 3. aplicar a malha
Copy-Item example.tfvars terraform.tfvars      # conferir os ARNs dentro
terraform init; terraform fmt; terraform validate; terraform plan; terraform apply

# 4. rodar o pipeline sor -> sot -> spec
aws glue start-job-run --job-name datamesh-poc-dev-mesh-job --region sa-east-1

# 5. validar (secoes Consultar + Teste de governanca)
# 6. ao terminar: terraform destroy (este repo; roles do P1 permanecem)
```

`plan`/`apply` **sem** `-var-file=` (`terraform.tfvars` carrega automático). Não commite
`terraform.tfvars` nem o state.

## Onde olhar o catálogo

A **camada é o database**; a **tabela é o dataset**. Não existe `datamesh-poc-dev-customers` —
`customers` é uma *tabela* dentro de cada database de camada.

| Database | Uso | Tabelas |
|----------|-----|---------|
| `datamesh-poc-dev-sor` | CSV origem | `transactions`, `customers` |
| `datamesh-poc-dev-sot` | Parquet (todas as linhas) | `transactions`, `customers` |
| `datamesh-poc-dev-spec` | Parquet (recorte) | `transactions` = `CONFIRMED`; `customers` = `ACTIVE` |

Console (`sa-east-1`): Glue → Databases → escolha a camada → Tables. Athena: workgroup
`datamesh-poc-dev`, data source `AwsDataCatalog`, database da camada.

> Logado como Não-consumidor, o catálogo **some** (LF nega DESCRIBE). Isso é o esperado, não é bug.

## Consultar (US-5)

1. Entre como o user da P2 (ou `yasmin-eng`, se estiver no trust do Projeto 1).
2. **Switch role → `datamesh-poc-dev-analytics-role`** (o consumo é pela role, não pela sua identidade).
3. Athena, `sa-east-1`, workgroup `datamesh-poc-dev`.
4. Consulte pelo database da **camada**:

```sql
SELECT * FROM "datamesh-poc-dev-spec"."transactions" LIMIT 10;
SELECT * FROM "datamesh-poc-dev-spec"."customers" LIMIT 10;
```

O workgroup grava resultados só em `datamesh-poc-dev-athena-results` (não use `primary`).

> Os grants LF estão nas **roles** (Glue + Analytics), não em users. O `s3.tf` também dá bucket
> policy de leitura à service-linked role do LF (`AWSServiceRoleForLakeFormationDataAccess`) —
> sem isso a query falha com 403 mesmo com os grants certos.

## Teste de governança (US-4) — o que prova o mesh

A mesma query, duas identidades, resultados opostos:

- **Com a `analytics-role`** (grant LF) → **lê** os dados. ✅ controle positivo.
- **Com o `datamesh-poc-lf-deny`** (IAM de consulta, mas **sem** grant LF) → **negado** por Lake
  Formation (`Insufficient Lake Formation permission(s): Required Describe`). ✅ controle negativo.

Esse contraste **é** a prova de governança. Se o não-consumidor conseguir ler, a conta ainda está
com `IAM_ALLOWED_PRINCIPALS` ativo — revise o pré-req 4.

> Um user **sem policy** só prova deny de **IAM**, não de LF. O não-consumidor precisa *poder*
> chamar as APIs (policy de Athena/Glue/`GetDataAccess`) e *não ter* grant LF.

## Adicionar dado ou tabela

- **Mais dado numa tabela existente:** CSV em `s3://datamesh-poc-dev-sor/<tabela>/dt=2026-08-01|02/`
  (mesmas colunas; `event_ts` nesses `dt`) → `start-job-run`. Não invente `dt` nova.
- **Tabela nova:** altere o Terraform (catálogo + partições + seed + grants LF + lógica do job) e
  `apply`; depois rode o job. Nunca crie tabela pelo console — schema é IaC-owned.

## Job (US-3)

O `apply` publica o seed no `sor` e o script em `s3://datamesh-poc-dev-sor/scripts/mesh_job.py`.
O job lê o CSV, grava Parquet no `sot` (todas as linhas) e no `spec` (recorte). Escreve só nos
prefixos `dt` já declarados, por **path S3** — não cria schema/partição nem chama `DeleteObject`.
Logs: `/aws-glue/*`.

## Destroy (US-7)

```powershell
terraform destroy
```
Remove só recursos **deste** state (buckets com `force_destroy`). As roles do Projeto 1
**permanecem** — prova o isolamento entre os projetos. Não use o destroy do Projeto 1 para apagar
buckets.

---

## Replicar em outra conta (malhas isoladas)

O **modelo** (identidade num repo, malha no outro) serve em qualquer conta, mas o código **não** é
multi-conta pronto: validations e a SLR do LF assumem `082846230365`. Em cada conta nova: clonar os
dois projetos, aplicar o Projeto 1, configurar o LF **daquela** conta, ajustar os ARNs no
`terraform.tfvars`, generalizar a validation de account-id, e aplicar. Isso gera **malhas isoladas**
(uma POC por conta) — não um consumidor na conta B lendo o `spec` da conta A.

## Multi-conta de verdade (o que esta POC ainda NÃO faz)

Para um analista na **conta B** ler tabelas da **conta A**, faltaria código que não existe aqui:

1. Share Lake Formation / RAM da tabela (ou LF-tag) de A para B.
2. Grant LF **em A** para `arn:aws:iam::CONTA-B:role/<analytics-de-B>`.
3. Na B: **resource link** Glue apontando para A + grant local no link.
4. Trust IAM cruzado no Projeto 1 (hoje só mesma conta; account-id fixo).
5. Query no workgroup **da B**, resultados no bucket **da B**.
6. Settings LF vazios em A **e** B. No destroy: revogar o share **antes** de apagar tabelas.

Ordem: identidade A → malha A → share → links na B → query na B. Não precisa (no 1º recorte): SSO,
CMK, crawler, EventBridge. Enquanto share + resource link não existirem, trate como single-account.

## Verificações

```powershell
.\tests\verify.ps1                  # fmt + validate
```
Checklist manual (Não-consumidor, Não-escritor, destroy): `tests/checklist.md`.

## Extensões AI-DLC

Security Baseline, Resiliency Baseline e PBT: **desabilitadas** (decisão de POC).