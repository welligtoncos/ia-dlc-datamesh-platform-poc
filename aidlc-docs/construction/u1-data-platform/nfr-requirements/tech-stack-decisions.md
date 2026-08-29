# Tech Stack Decisions — u1-data-platform

| Decisão | Escolha | Justificativa |
|---------|---------|----------------|
| Linguagem / IaC | Terraform HCL | PRD / RNF1 |
| Terraform | `required_version >= 1.7.5` | RNF1 |
| Provider AWS | `hashicorp/aws ~> 5.0` | RNF1 |
| Lockfile | Commitar `.terraform.lock.hcl` | Reproduzibilidade |
| Região | Variável `aws_region` default `sa-east-1` | Contrato |
| Backend | Local + cópia manual opcional | Q3-B |
| Glue | 4.0, Spark + Python, `G.1X` × 2 workers | Q5-A; CSV→Parquet→recorte |
| Script | Python no repo (`scripts/`), publicado em `sor/scripts/` | Requisitos |
| Criptografia | SSE-S3 | Contrato Projeto 1 (sem KMS) |
| Secrets no git | `example.tfvars` (ARNs do contrato); `*.tfvars` no gitignore | Q4-B / PRD |
| Testes | `terraform validate` + `tests/` (checklist, sem CI) | Q7-B |
| CI | Nenhum nesta POC | Fora de escopo |
| Observabilidade | CLI + logs Glue + README | Q6-B |
| Runtime app | Nenhum além do Glue Job | Sem API/UI |

## Fora de stack

- `aws_iam_role` / `aws_iam_policy`
- SSE-KMS / CMK
- Glue Crawler, Python Shell
- CDK, Pulumi, CloudFormation
- Backend remoto, encryption do state
- GitHub Actions, VPC obrigatória
