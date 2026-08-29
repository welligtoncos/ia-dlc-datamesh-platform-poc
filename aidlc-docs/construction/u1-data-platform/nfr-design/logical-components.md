# Logical Components — u1-data-platform

Componentes lógicos **NFR** (não são StorageAndQuery / CatalogSeed / GlueJob / LakeFormationGov / OutputContract). Sem fila, cache ou circuit breaker.

| Componente | Responsabilidade |
|------------|------------------|
| GitIgnore | Excluir state local, backups de state, `*.tfvars` (inclui `terraform.tfvars`), `.terraform/` |
| ExampleTfvars | Commitado: prefix, env, região, nomes do contrato, `glue_role_arn` / `analytics_role_arn` do contrato da POC |
| Lockfile | `.terraform.lock.hcl` versionado |
| Readme | fmt/validate/apply (sem `-var-file=`), start-job, query Athena, destroy isolado; US-4/US-5/US-7 |
| VerifyScript | `tests/` — validate + checklist de query/deny (Não-consumidor, Não-escritor). Sem retry de `apply` |

## Integração

```
P1 -> Terraform CLI (retry nativo)
     -> malha + job
     -> VerifyScript / README (query, denies, destroy)
GitIgnore protege state e tfvars reais
ExampleTfvars e Lockfile entram no git
Job reexecutado sobrescreve particoes dt
Destroy usa force_destroy nos buckets versionados
```

## Fora deste desenho

- Makefile
- CI
- CloudWatch alarms
- Backend remoto
- Lifecycle de versões / Object Lock
- IAM resources
