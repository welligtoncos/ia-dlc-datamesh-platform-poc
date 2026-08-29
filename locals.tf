locals {
  expected_account_id = "082846230365"
  name_prefix         = "${var.project_prefix}-${var.environment}"
  job_name            = "${local.name_prefix}-mesh-job"
  lf_service_role_arn = "arn:aws:iam::${local.expected_account_id}:role/aws-service-role/lakeformation.amazonaws.com/AWSServiceRoleForLakeFormationDataAccess"

  sor_bucket            = coalesce(var.sor_bucket, "${local.name_prefix}-sor")
  sot_bucket            = coalesce(var.sot_bucket, "${local.name_prefix}-sot")
  spec_bucket           = coalesce(var.spec_bucket, "${local.name_prefix}-spec")
  athena_results_bucket = coalesce(var.athena_results_bucket, "${local.name_prefix}-athena-results")
  athena_workgroup      = coalesce(var.athena_workgroup, local.name_prefix)

  dt_partitions = ["2026-08-01", "2026-08-02"]

  buckets = {
    sor            = local.sor_bucket
    sot            = local.sot_bucket
    spec           = local.spec_bucket
    athena_results = local.athena_results_bucket
  }

  layer_keys = ["sor", "sot", "spec"]

  databases = {
    sor  = "${local.name_prefix}-sor"
    sot  = "${local.name_prefix}-sot"
    spec = "${local.name_prefix}-spec"
  }

  table_columns = [
    { name = "id", type = "string" },
    { name = "event_ts", type = "string" },
    { name = "customer_id", type = "string" },
    { name = "amount", type = "double" },
    { name = "currency", type = "string" },
    { name = "status", type = "string" },
  ]

  customer_columns = [
    { name = "customer_id", type = "string" },
    { name = "event_ts", type = "string" },
    { name = "name", type = "string" },
    { name = "segment", type = "string" },
    { name = "status", type = "string" },
  ]

  csv_serde = {
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"
    ser_de        = "org.apache.hadoop.hive.serde2.lazy.LazySimpleSerDe"
    parameters = {
      "field.delim"            = ","
      "skip.header.line.count" = "1"
    }
  }

  parquet_serde = {
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"
    ser_de        = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
    parameters    = {}
  }

  seed_rows = csvdecode(file("${path.module}/data/transactions.csv"))

  seed_csv_by_dt = {
    for dt in local.dt_partitions :
    dt => join("", concat(
      ["id,event_ts,customer_id,amount,currency,status\n"],
      [
        for r in local.seed_rows :
        "${r.id},${r.event_ts},${r.customer_id},${r.amount},${r.currency},${r.status}\n"
        if substr(r.event_ts, 0, 10) == dt
      ]
    ))
  }

  customer_seed_rows = csvdecode(file("${path.module}/data/customers.csv"))

  customer_seed_csv_by_dt = {
    for dt in local.dt_partitions :
    dt => join("", concat(
      ["customer_id,event_ts,name,segment,status\n"],
      [
        for r in local.customer_seed_rows :
        "${r.customer_id},${r.event_ts},${r.name},${r.segment},${r.status}\n"
        if substr(r.event_ts, 0, 10) == dt
      ]
    ))
  }

  tags = {
    Project     = var.project_prefix
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
