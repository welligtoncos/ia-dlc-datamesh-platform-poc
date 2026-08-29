# Deployment Architecture — u1-data-platform

## Topologia

P1 aplica Terraform **na workstation**, contra **uma conta AWS** (`082846230365`), região `sa-east-1` (ou `var.aws_region`). Sem pipeline, sem VPC, sem compute além do Glue Job. Credenciais: default chain.

O Projeto 1 **já deve estar aplicado**. Este stack só consome os ARNs.

```mermaid
flowchart TD
    P1["P1 workstation"]
    TF["Terraform local state"]
    AWS["AWS account 082846230365"]
    S3["S3 four buckets"]
    Cat["Glue catalog"]
    Job["Glue Job"]
    LF["Lake Formation"]
    Ath["Athena workgroup"]
    GlueR["glue_role Projeto 1"]
    AnR["analytics_role Projeto 1"]
    P1 --> TF
    TF --> AWS
    AWS --> S3
    AWS --> Cat
    AWS --> Job
    AWS --> LF
    AWS --> Ath
    Job -->|AssumeRole| GlueR
    P2["P2 analyst"] -->|AssumeRole| AnR
    P2 --> Ath
    Proj1["Projeto 1"] -.->|glue_role_arn analytics_role_arn| TF
```

## Alternativa em texto

```
P1 (CLI, default credential chain)
    --> terraform apply (state local deste repo)
        --> AWS conta 082846230365 / sa-east-1
            --> 4 buckets S3 STANDARD (force_destroy)
            --> workgroup Athena
            --> 3 Glue databases + transactions + dt
            --> seed CSV + script em sor
            --> Glue Job 4.0 (2 x G.1X) assume glue_role
            --> LF register + grants (lakeformation.tf)
            --> outputs: buckets, job, workgroup, databases

Runtime (nao e outro stack):
    P1 start-job --> Glue assume glue_role --> sor -> sot -> spec
    P2 assume analytics_role --> Athena no workgroup --> results bucket

Fora deste apply:
    IAM roles (Projeto 1)
    VPC, EventBridge, log group dedicado
```

## Pré-condição

1. Projeto 1 aplicado na **mesma** conta/região, com os nomes do contrato.
2. `example.tfvars` copiado para `terraform.tfvars` local (não commitado). `plan`/`apply` **sem** `-var-file=` (auto-load).
3. `glue_role_arn` e `analytics_role_arn` apontam para roles existentes (BR-VAL).

## Ciclo nesta unidade

1. `terraform init` / `fmt` / `validate` / `plan` / `apply`
2. Seed e script já no `sor` após o apply
3. P1 dispara o job (CLI / console)
4. P2 consulta Athena no workgroup `datamesh-poc-dev`
5. `tests/` / README: US-4 (Não-consumidor), US-5 (Não-escritor), US-7
6. `terraform destroy` — apaga só recursos **deste** state (buckets com `force_destroy`)

## Isolamento

- Uma unidade, um state local, um apply, um destroy.
- Destroy deste repo **não** remove as roles do Projeto 1.
- Destroy do Projeto 1 **não** remove buckets/workgroup/job/catálogo/LF desta unidade.
- Compartilhamento: `aidlc-docs/construction/shared-infrastructure.md`.

## Layout de implantação (código ainda não gerado)

Root do workspace (não `src/`, não `terraform/`):

```
versions.tf
provider.tf
variables.tf
s3.tf
catalog.tf
glue.tf
athena.tf
lakeformation.tf
outputs.tf
example.tfvars
.gitignore
scripts/
tests/
```
