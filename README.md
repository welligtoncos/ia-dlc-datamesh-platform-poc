# Plataforma Data Mesh (POC) — Projeto 2

> **Para que serve:** POC que prova **governança de acesso a dados em camadas** — quem tem grant
> lê, quem não tem é **bloqueado pelo Lake Formation** (não só pelo IAM). Esta é a metade
> **plataforma**; a metade **identidade** vive no Projeto 1 (`ia-dlc-infra-role-datamesh-poc`).
> Os dois juntos formam o mesh.

Provisiona a malha de dados (S3, Glue catalog, Glue Job, Athena, Lake Formation mínimo) na conta `082846230365`, região `sa-east-1`.

**Não cria IAM.** Consome roles do Projeto 1 (`ia-dlc-infra-role-datamesh-poc`).

Unidade: `u1-data-platform`. Camadas: `sor` / `sot` / `spec` (nunca bronze/silver/gold).

## Pré-requisitos

1. Projeto 1 **já aplicado** (mesmos nomes/conta/região).
2. Terraform `>= 1.7.5`.
3. Credenciais AWS na default chain (`AWS_PROFILE` / env). Sem variável `aws_profile`.
4. **Configurar o Lake Formation da conta** (uma vez, manual — este stack não gerencia settings):
   - registrar o principal do apply como **Data Lake Admin**;
   - **remover `IAM_ALLOWED_PRINCIPALS`** dos `CreateDatabase/CreateTableDefaultPermissions`
     (senão a governança fica desligada e o teste de deny não prova nada).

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

Detalhe: `aidlc-docs/construction/shared-infrastructure.md`.

## Como trabalhar

Dois repositórios, **uma conta** (`082846230365`). **Projeto 1** = quem pode assumir as roles. **Projeto 2** (este) = malha, catálogo, job, grants LF.

Modo suportado: Projeto 1 aplicado → settings LF manuais → `apply` deste repo → job → assume Analytics → query no workgroup `datamesh-poc-dev`.

| Papel | Quem | O que faz |
|-------|------|-----------|
| Engenheiro (P1) | User/role **Data Lake Admin** (nesta conta: ex. `yasmin-eng`) | `apply` / `destroy` deste repo; `start-job-run` |
| Analista (P2) | User no `analytics_principal_arns` do Projeto 1 | **Assume** `datamesh-poc-dev-analytics-role` e consulta Athena |
| Glue Job | Role do Projeto 1 | Materializa `sor` → `sot` → `spec` |
| Não-consumidor (LF) | Identidade **com** IAM de consulta e **sem** grant LF (ex. `datamesh-poc-lf-deny`) | Mesma query da US-5 → deny de **Lake Formation** |
| Fora do trust (P1) | ARN **fora** de `analytics_principal_arns` | Não assume a role Analytics (teste do Projeto 1, não deste repo) |

`yasmin-eng` e `datamesh-poc-lf-deny` são exemplos desta conta, não recursos deste Terraform.

**Não** crie tabela no Glue/Athena console. Schema e partições `dt` só no Terraform. Job não cria database/tabela/partição.

### Catálogo (onde olhar)

A **camada** é o database. A **tabela** é o dataset. Não existe `datamesh-poc-dev-customers`.

| Database | Uso | Tabelas |
|----------|-----|---------|
| `datamesh-poc-dev-sor` | CSV origem | `transactions`, `customers` |
| `datamesh-poc-dev-sot` | Parquet (todas as linhas) | `transactions`, `customers` |
| `datamesh-poc-dev-spec` | Parquet (recorte) | `transactions` = `CONFIRMED`; `customers` = `ACTIVE` |

Console: região **`sa-east-1`**. Glue → Databases → um dos três acima → Tables. Lake Formation → Data catalog → **Databases** (não procure um database com o nome da tabela). Athena: workgroup **`datamesh-poc-dev`**, data source `AwsDataCatalog`, escolha o database da camada.

Logado como Não-consumidor (LF) o catálogo **some** (LF nega DESCRIBE). Isso é esperado. Use o admin + assume Analytics para ver e consultar.

### Consultar (US-5)

1. Entre como o user da P2 (ou o engenheiro, se o ARN estiver no trust do Projeto 1).
2. Switch role → `datamesh-poc-dev-analytics-role`.
3. Athena, `sa-east-1`, workgroup `datamesh-poc-dev`.
4. SQL (database da **camada**, não um database com o nome da tabela):

```sql
SELECT * FROM "datamesh-poc-dev-spec"."customers" LIMIT 10;
SELECT * FROM "datamesh-poc-dev-spec"."transactions" LIMIT 10;
```

O workgroup grava resultados só em `datamesh-poc-dev-athena-results`. Não use `primary` nem “Athena managed results”.

Grant LF já está nas **roles** (Glue + Analytics), não no user. Não dê grant ao engenheiro neste stack. Athena lê S3 via role de serviço do LF; este repo coloca **bucket policy** permitindo `ListBucket`/`GetObject` nessa role (`s3.tf`). Sem isso a query falha com 403 na `AWSServiceRoleForLakeFormationDataAccess`.

### Nova tabela ou mais dado

- **Dado na tabela existente:** CSV no prefixo `s3://datamesh-poc-dev-sor/<tabela>/dt=2026-08-01|02/` (colunas iguais; `event_ts` nesses `dt`) → `start-job-run`. Não invente `dt` nova.
- **Tabela nova:** Terraform (catálogo + partições + seed + grants LF) **e** a entrada em `DATASETS` em `scripts/mesh_job.py`. Depois `apply` e rode o job. Sem o Python o catálogo aparece e o job ignora a tabela.

### Governança

IAM (Projeto 1) = pode chamar a API. LF (este repo) = pode ver o dado. Os dois precisam ser verdadeiros para a P2. Settings da conta: admin + defaults **vazios** (pré-req 4). Não recrie IAM aqui.

Não-consumidor **LF** (US-4 deste repo) ≠ identidade fora do trust (Projeto 1). User sem policy IAM só prova deny de IAM.

### Fora de escopo

Multi-conta **não é objetivo** deste repo (nem do Projeto 1). Validations e a SLR do LF estão fixas em `082846230365`. Trocar o account-id no `example.tfvars` **não** aplica em outra conta. Consumidor na conta B lendo o `spec` da conta A exigiria share LF/RAM, resource link e trust cruzado — isso **não existe** nestes repositórios. Trabalhe como **uma conta** (seções acima).

## Apply (PowerShell)

```powershell
Copy-Item example.tfvars terraform.tfvars
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

`plan` / `apply` **sem** `-var-file=` (`terraform.tfvars` é carregado automaticamente). Não commite `terraform.tfvars` nem o state.

## Job (US-3)

O apply publica o seed em `sor` e o script em `s3://datamesh-poc-dev-sor/scripts/mesh_job.py`.

```powershell
aws glue start-job-run --job-name datamesh-poc-dev-mesh-job --region sa-east-1
```

O job lê CSV no `sor`, grava Parquet no `sot` (todas as linhas) e no `spec` (`transactions`: `status = CONFIRMED`; `customers`: `status = ACTIVE`). Escreve só nos prefixos `dt` já declarados no catálogo. Não cria schema/partição. Não chama `DeleteObject` (overwrite = `PutObject` em `data.parquet`).

Logs: prefixo nativo `/aws-glue/*`.

## Athena (US-5)

Ver **Como trabalhar → Consultar**. Role Analytics, workgroup `datamesh-poc-dev`, database da camada (`…-sor` / `…-sot` / `…-spec`).

## Teste de governança (US-4)

O Não-consumidor **LF** precisa **poder** chamar as APIs pelo IAM, mas **não** ter grant no Lake Formation.
Um usuário sem policy só prova deny de IAM, não de LF. Identidade fora de `analytics_principal_arns` prova o trust do Projeto 1, não este teste.

1. Criar user de teste + policy de consulta (Athena/Glue/GetDataAccess), sem nenhum grant LF.
2. Configurar um profile AWS para ele.
3. Rodar a mesma query da US-5 com esse profile → deve falhar com erro de
   **Lake Formation / insufficient permissions**.

Se a query retornar dados, a governança está desligada — verifique o passo 4 dos pré-requisitos.

## Verificações

```powershell
.\tests\verify.ps1
```

Só `terraform fmt -check` e `terraform validate` (precisa de `terraform init` antes). US-4, US-5 e US-7 são manuais: `tests/checklist.md`.

## Destroy (US-7)

```powershell
terraform destroy
```

Remove só recursos **deste** state (buckets com `force_destroy`). As roles do Projeto 1 **permanecem**. Não rode o destroy do Projeto 1 para apagar buckets.

## Extensões AI-DLC

Security Baseline, Resiliency Baseline e PBT: desabilitadas.