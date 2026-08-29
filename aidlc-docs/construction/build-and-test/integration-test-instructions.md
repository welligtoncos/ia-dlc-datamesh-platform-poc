# Instruções de Testes de Integração

Uma unidade neste repo. Integração = **malha na conta** + **roles do Projeto 1** (externo).

## Cenários de Teste

### Cenário 1: Apply cria a malha e consome as roles

- **Descrição**: `terraform apply` materializa buckets, catálogo, job, workgroup, LF
- **Setup**: Projeto 1 aplicado; `terraform.tfvars`; caller LF admin
- **Etapas**: `terraform apply` (sem `-var-file=`)
- **Resultados Esperados**: apply sem erro; outputs de 4 buckets, job, workgroup, 3 databases; **sem** output de role ARNs
- **Limpeza**: `terraform destroy` (não apaga roles do Projeto 1)

### Cenário 2: Glue Job assume `glue_role_arn` e materializa sot/spec

- **Descrição**: job lê seed no `sor`, grava Parquet nas `dt` já declaradas
- **Setup**: apply concluído; seed em `transactions/dt=2026-08-01|02/`
- **Etapas**: `aws glue start-job-run --job-name datamesh-poc-dev-mesh-job --region sa-east-1`
- **Resultados Esperados**: SUCCEEDED; objetos `data.parquet` em sot/spec; `spec` só `CONFIRMED`; job não cria partição
- **Limpeza**: reexecução sobrescreve o mesmo key; destroy no fim da POC

### Cenário 3: Athena no workgroup da POC

- **Descrição**: P2 assume Analytics e consulta as três tabelas
- **Setup**: job SUCCEEDED
- **Etapas**: `StartQueryExecution` no workgroup `datamesh-poc-dev`
- **Resultados Esperados**: SELECT permitido; resultados só no bucket `athena-results`; outro workgroup negado
- **Limpeza**: nenhuma (objetos de results somem no destroy)

## Configurar Ambiente

Não há docker-compose. Só AWS + Terraform.

## Executar

Não há suite Maven/npm. Use apply + CLI conforme acima. Checklist: `tests/checklist.md`.

## Limpeza

```powershell
terraform destroy
```
