# Instruções de Testes de Segurança

Security Baseline **desabilitada**. Controles desta POC: BPA, SSE-S3, LF mínimo, sem IAM neste repo.

## Verificações estáticas

```powershell
Select-String -Path *.tf -Pattern 'resource\s+"aws_iam_'
```

Esperado: **zero** matches.

Buckets: Block Public Access completo, versioning, SSE-S3, `BucketOwnerEnforced`, sem website.

`*.tfvars` e state no `.gitignore` (`!example.tfvars`).

## US-4 — Não-consumidor (LF)

Identidade da mesma conta **sem** grant LF nas locations/tabelas.

- Pedido de `GetDataAccess` / leitura das camadas → **negado**
- Glue (com grant) → dados R/W nas camadas; sem ALTER/DROP/CREATE TABLE
- Analytics (com grant) → SELECT/DESCRIBE; sem INSERT/DELETE nas camadas

## US-5 — Não-escritor (IAM + LF)

Com a role Analytics **com** grant de leitura:

```powershell
# Deve falhar (Put/Delete nas camadas)
aws s3 cp .\README.md s3://datamesh-poc-dev-sor/probe.txt --profile analytics-session
```

`StartQueryExecution` fora do workgroup `datamesh-poc-dev` → negado.

## Não executar

Varredura de vulnerabilidades, pentest ou SCA automatizado (fora do escopo).
