variable "project_prefix" {
  type        = string
  description = "Prefixo de nomes (contrato com o Projeto 1)."
  default     = "datamesh-poc"
}

variable "environment" {
  type        = string
  description = "Ambiente unico desta POC."
  default     = "dev"
}

variable "aws_region" {
  type        = string
  description = "Regiao AWS."
  default     = "sa-east-1"
}

variable "sor_bucket" {
  type        = string
  description = "Nome do bucket SOR. Null deriva de prefix-env-sor."
  default     = null
}

variable "sot_bucket" {
  type        = string
  description = "Nome do bucket SOT. Null deriva de prefix-env-sot."
  default     = null
}

variable "spec_bucket" {
  type        = string
  description = "Nome do bucket SPEC. Null deriva de prefix-env-spec."
  default     = null
}

variable "athena_results_bucket" {
  type        = string
  description = "Nome do bucket de resultados Athena. Null deriva de prefix-env-athena-results."
  default     = null
}

variable "athena_workgroup" {
  type        = string
  description = "Nome do workgroup Athena. Null deriva de prefix-env."
  default     = null
}

variable "glue_role_arn" {
  type        = string
  description = "ARN da execution role Glue ja criada no Projeto 1. Nao e criada neste stack."

  validation {
    condition     = can(regex("^arn:aws:iam::082846230365:role/.+", var.glue_role_arn))
    error_message = "glue_role_arn deve ser ARN de IAM role na conta 082846230365."
  }
}

variable "analytics_role_arn" {
  type        = string
  description = "ARN da role Analytics ja criada no Projeto 1. Nao e criada neste stack."

  validation {
    condition     = can(regex("^arn:aws:iam::082846230365:role/.+", var.analytics_role_arn))
    error_message = "analytics_role_arn deve ser ARN de IAM role na conta 082846230365."
  }
}
