output "sor_bucket" {
  description = "Nome do bucket da camada SOR."
  value       = aws_s3_bucket.this["sor"].bucket
}

output "sot_bucket" {
  description = "Nome do bucket da camada SOT."
  value       = aws_s3_bucket.this["sot"].bucket
}

output "spec_bucket" {
  description = "Nome do bucket da camada SPEC."
  value       = aws_s3_bucket.this["spec"].bucket
}

output "athena_results_bucket" {
  description = "Nome do bucket de resultados Athena."
  value       = aws_s3_bucket.this["athena_results"].bucket
}

output "glue_job_name" {
  description = "Nome do Glue Job da malha."
  value       = aws_glue_job.mesh.name
}

output "athena_workgroup" {
  description = "Nome do workgroup Athena."
  value       = aws_athena_workgroup.poc.name
}

output "sor_database" {
  description = "Nome do database Glue da camada SOR."
  value       = aws_glue_catalog_database.layer["sor"].name
}

output "sot_database" {
  description = "Nome do database Glue da camada SOT."
  value       = aws_glue_catalog_database.layer["sot"].name
}

output "spec_database" {
  description = "Nome do database Glue da camada SPEC."
  value       = aws_glue_catalog_database.layer["spec"].name
}
