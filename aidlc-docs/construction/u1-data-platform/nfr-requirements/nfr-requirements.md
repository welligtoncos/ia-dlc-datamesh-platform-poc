# NFR Requirements — u1-data-platform

POC da plataforma de dados. Sem UI. Extensões Security Baseline, Resiliency e PBT **N/A**. Sem IAM neste repo.

## Escalabilidade

- Quatro buckets, um job, três tabelas `transactions`, seed de dezenas de linhas.
- Sem autoscaling, partições dinâmicas criadas pelo job, nem vários workgroups.

## Desempenho

- Sem SLO numérico de `plan`/`apply`, job ou Athena.
- Apply e job em tempo de engenheiro (minutos) são aceitáveis. Athena “responde na prática”.

## Disponibilidade / DR

- Uma região (`aws_region`, default `sa-east-1`).
- Sem HA, failover ou RTO/RPO formais.
- State **local** no disco do P1; **cópia manual opcional**. Sem backend S3/DynamoDB.

## Segurança operacional

- Governança de dados: LF + roles do Projeto 1 (design funcional).
- Buckets: SSE-S3, Block Public Access, versioning (já fechados).
- `.gitignore`: state, backups de state, `*.tfvars` (inclui `terraform.tfvars`).
- `example.tfvars` commitado com os ARNs do **contrato** da POC (documentação); valores operacionais ficam no `terraform.tfvars` local.
- Fail-fast: ARNs de role com account-id `082846230365`.
- Sem encriptação extra do state local. Sem KMS.

## Confiabilidade / observabilidade

- Sem alarmes CloudWatch nesta unidade.
- Falhas visíveis no CLI; logs nativos do Glue.
- README descreve apply, start-job, query Athena, destroy isolado e denies (US-4 / US-5 / US-7).

## Manutenibilidade

- Barra: `terraform fmt` e `terraform validate`.
- `tests/` documenta/executa validate e o checklist de query/deny (sem CI).
- README: apply (sem `-var-file=`), job, Athena, destroy.

## Usabilidade

- N/A para UI. Usabilidade = variáveis nomeadas + `example.tfvars` + README PowerShell.

## Conformidade com extensões

| Extensão | Status |
|----------|--------|
| Security Baseline | N/A |
| Resiliency Baseline | N/A |
| Property-Based Testing | N/A |
