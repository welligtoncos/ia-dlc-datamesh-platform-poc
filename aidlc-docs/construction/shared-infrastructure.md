# Shared Infrastructure — contrato com o Projeto 1 (lado consumidor)

Este repositório (Projeto 2) **não cria** IAM. Consome as roles já aplicadas no Projeto 1 (`ia-dlc-infra-role-datamesh-poc`) e **possui** a malha de dados.

Documento espelhado no consumidor para **anti-drift**: se um nome ou ARN divergir do Projeto 1, o apply desta unidade falha ou a POC quebra. Não editar o Projeto 1 a partir daqui.

## Conta e região

| Item | Contrato |
|------|----------|
| Conta | `082846230365` |
| Região | `aws_region` (default `sa-east-1`) |
| Prefixo | `project_prefix` (default `datamesh-poc`) |
| Ambiente | `environment` (default `dev`) |

## O que este projeto consome do Projeto 1

| Entrada | Valor default do contrato | Uso |
|---------|---------------------------|-----|
| `glue_role_arn` | `arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role` | Execution role do Glue Job; grants LF de escrita nas camadas |
| `analytics_role_arn` | `arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role` | Consulta Athena; grants LF de leitura |
| `access_role_arn` | `null` | Não usado neste repo |

Validação: ARN de IAM **role** e account-id `082846230365` (BR-VAL). Este stack **não** publica esses ARNs como output.

## O que este projeto cria / possui (Projeto 1 só referencia)

| Recurso | Nome default |
|---------|--------------|
| Bucket SOR | `datamesh-poc-dev-sor` |
| Bucket SOT | `datamesh-poc-dev-sot` |
| Bucket SPEC | `datamesh-poc-dev-spec` |
| Bucket Athena results | `datamesh-poc-dev-athena-results` |
| Workgroup Athena | `datamesh-poc-dev` |
| Databases Glue | `datamesh-poc-dev-sor`, `datamesh-poc-dev-sot`, `datamesh-poc-dev-spec` |
| Tabela | `transactions` (nas três DBs) |
| Glue Job | `datamesh-poc-dev-mesh-job` |

Schema Glue, seed, job e Lake Formation são **IaC-owned neste** repositório.

## Ordem

1. Aplicar **Projeto 1** (roles existem; policies já citam estes nomes de bucket/workgroup).
2. Aplicar **Projeto 2** (cria os nomes; registra LF; job assume `glue_role_arn`).
3. Destroy **Projeto 2** primeiro se for desmontar a malha (não apaga roles).
4. Destroy **Projeto 1** não apaga buckets, job, catálogo, workgroup nem grants desta unidade.

## Anti-drift

Alterar prefixo, env, conta ou nomes de bucket/workgroup **só** se o Projeto 1 for atualizado na mesma mudança. Defaults deste repo devem permanecer iguais aos defaults do `shared-infrastructure.md` do Projeto 1.
