# Instruções de Testes End-to-End

Jornada completa do P1/P2. Sem UI.

## Fluxo

```
Projeto 1 ja aplicado
    -> copy example.tfvars -> terraform.tfvars
    -> terraform apply
    -> seed + script no sor; catalogo + LF
    -> aws glue start-job-run
    -> P2 assume analytics_role -> Athena no workgroup
    -> checklist US-4 / US-5
    -> terraform destroy
    -> roles do Projeto 1 permanecem (US-7)
```

## Etapas

### 1. Apply

```powershell
Copy-Item example.tfvars terraform.tfvars
terraform init
terraform apply
terraform output
```

### 2. Job

```powershell
aws glue start-job-run --job-name datamesh-poc-dev-mesh-job --region sa-east-1
```

Aguardar SUCCEEDED. Conferir `s3://datamesh-poc-dev-sot/transactions/dt=2026-08-01/data.parquet` (e `02`, e `spec`).

### 3. Consulta (P2)

No workgroup `datamesh-poc-dev`:

```sql
SELECT dt, status, COUNT(*) AS n
FROM "datamesh-poc-dev-spec"."transactions"
GROUP BY dt, status;
```

`spec` só `CONFIRMED`. `sot` tem todas as linhas do seed (14).

### 4. Controles negativos

Ver `tests/checklist.md` (Não-consumidor, Não-escritor, outro workgroup).

### 5. Destroy

```powershell
terraform destroy
aws iam get-role --role-name datamesh-poc-dev-glue-role
aws iam get-role --role-name datamesh-poc-dev-analytics-role
```

Roles **ainda existem**. Buckets/job/catálogo/workgroup/LF deste state sumiram.

## Sem UI

Não há `data-testid` / testes de browser.
