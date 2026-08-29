# Copie para terraform.tfvars (gitignored). plan/apply sem -var-file=
# ARNs do contrato — roles criadas no Projeto 1, nao neste repo.

project_prefix = "datamesh-poc"
environment    = "dev"
aws_region     = "sa-east-1"

sor_bucket            = "datamesh-poc-dev-sor"
sot_bucket            = "datamesh-poc-dev-sot"
spec_bucket           = "datamesh-poc-dev-spec"
athena_results_bucket = "datamesh-poc-dev-athena-results"
athena_workgroup      = "datamesh-poc-dev"

glue_role_arn      = "arn:aws:iam::082846230365:role/datamesh-poc-dev-glue-role"
analytics_role_arn = "arn:aws:iam::082846230365:role/datamesh-poc-dev-analytics-role"
