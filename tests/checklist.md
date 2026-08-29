# Checklist de verificação — u1-data-platform

Depois de `apply` + start do job. Sem CI. Sem retry automático de apply.

## Pré-condição

- [ ] Projeto 1 aplicado na conta `082846230365` / `sa-east-1`
- [ ] Lake Formation da conta: Data Lake Admin no caller do apply **e** `CreateDatabase/CreateTableDefaultPermissions` vazios (sem `IAM_ALLOWED_PRINCIPALS`). Ver README pré-req 4. Este stack **não** gerencia settings.
- [ ] `terraform.tfvars` local (cópia de `example.tfvars`); comandos **sem** `-var-file=`

## US-4 — Não-consumidor (Lake Formation)

Identidade da mesma conta **com** IAM de consulta (Athena/Glue/`GetDataAccess`) e **sem** grant LF nas locations/tabelas desta POC. User sem policy só prova deny IAM.

- [ ] A mesma query da US-5 com esse profile falha com **Lake Formation / insufficient permissions** (não só `no identity-based policy`)
- [ ] Glue (com grant) lê/escreve dados nas camadas
- [ ] Analytics (com grant) lê as camadas
- [ ] Nenhum `aws_iam_role` / `aws_iam_policy` neste repositório

## US-5 — Athena + Não-escritor

Assumir `analytics_role_arn` (trust do Projeto 1). Job já materializou `sot`/`spec`.

- [ ] `StartQueryExecution` no workgroup `datamesh-poc-dev` permitido
- [ ] SELECT em `datamesh-poc-dev-sor.transactions`, `…-sot.transactions`, `…-spec.transactions`
- [ ] Resultados só em `datamesh-poc-dev-athena-results`
- [ ] `StartQueryExecution` em **outro** workgroup negado
- [ ] Put/Delete em `sor` / `sot` / `spec` com a role Analytics **negado** (Não-escritor)

Exemplo de query (após o job):

```sql
SELECT dt, status, COUNT(*) AS n
FROM "datamesh-poc-dev-spec"."transactions"
GROUP BY dt, status;
```

`spec` deve ter só `CONFIRMED`. `sot` tem todas as linhas do seed.

## US-7 — Destroy isolado

- [ ] `terraform destroy` deste repo remove buckets, job, catálogo, workgroup e grants/registros LF deste state
- [ ] Após o destroy, `datamesh-poc-dev-glue-role` e `datamesh-poc-dev-analytics-role` **ainda existem**
- [ ] Destroy do Projeto 1 não é este destroy; buckets não pertencem àquele state
