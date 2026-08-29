# Instruções de Testes de Contrato

Contrato com o Projeto 1 (anti-drift). Sem Pact/OpenAPI.

## O que validar

| Item | Esperado |
|------|----------|
| Conta / região | `082846230365` / `sa-east-1` |
| Buckets | `datamesh-poc-dev-sor`, `-sot`, `-spec`, `-athena-results` |
| Workgroup | `datamesh-poc-dev` |
| Databases | `datamesh-poc-dev-sor`, `-sot`, `-spec` |
| Job | `datamesh-poc-dev-mesh-job` |
| `glue_role_arn` (entrada) | `arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role` |
| `analytics_role_arn` (entrada) | `arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role` |
| Outputs | nomes da malha apenas — **não** publicar role ARNs |
| `access_role_arn` | não usado (`null` no Projeto 1) |

Fonte: `aidlc-docs/construction/shared-infrastructure.md` e `example.tfvars`.

## Etapas

1. Comparar defaults/locals com o `shared-infrastructure.md` do Projeto 1.
2. Após apply: `terraform output` — 4 buckets, job, workgroup, 3 DBs.
3. Confirmar que `terraform output` **não** lista `glue_role_arn` / `analytics_role_arn`.
4. Validation Terraform: ARN que não seja role da conta `082846230365` falha no `plan`.

## Resultado esperado

Nomes idênticos aos que as policies do Projeto 1 já referenciam. Drift de prefixo/env/conta quebra o apply ou o job.
