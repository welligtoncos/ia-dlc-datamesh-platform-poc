resource "aws_glue_catalog_database" "layer" {
  for_each = local.databases
  name     = each.value
}

resource "aws_glue_catalog_table" "transactions" {
  for_each      = local.databases
  name          = "transactions"
  database_name = aws_glue_catalog_database.layer[each.key].name
  table_type    = "EXTERNAL_TABLE"

  parameters = merge(
    {
      EXTERNAL       = "TRUE"
      classification = each.key == "sor" ? "csv" : "parquet"
    },
    each.key == "sor" ? { "skip.header.line.count" = "1" } : {}
  )

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.this[each.key].bucket}/transactions/"
    input_format  = each.key == "sor" ? local.csv_serde.input_format : local.parquet_serde.input_format
    output_format = each.key == "sor" ? local.csv_serde.output_format : local.parquet_serde.output_format

    ser_de_info {
      serialization_library = each.key == "sor" ? local.csv_serde.ser_de : local.parquet_serde.ser_de
      parameters            = each.key == "sor" ? local.csv_serde.parameters : local.parquet_serde.parameters
    }

    dynamic "columns" {
      for_each = local.table_columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }

  partition_keys {
    name = "dt"
    type = "string"
  }
}

resource "aws_glue_partition" "transactions" {
  for_each = {
    for pair in setproduct(local.layer_keys, local.dt_partitions) :
    "${pair[0]}-${pair[1]}" => {
      layer = pair[0]
      dt    = pair[1]
    }
  }

  database_name    = aws_glue_catalog_database.layer[each.value.layer].name
  table_name       = aws_glue_catalog_table.transactions[each.value.layer].name
  partition_values = [each.value.dt]

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.this[each.value.layer].bucket}/transactions/dt=${each.value.dt}/"
    input_format  = each.value.layer == "sor" ? local.csv_serde.input_format : local.parquet_serde.input_format
    output_format = each.value.layer == "sor" ? local.csv_serde.output_format : local.parquet_serde.output_format

    ser_de_info {
      serialization_library = each.value.layer == "sor" ? local.csv_serde.ser_de : local.parquet_serde.ser_de
      parameters            = each.value.layer == "sor" ? local.csv_serde.parameters : local.parquet_serde.parameters
    }

    dynamic "columns" {
      for_each = local.table_columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }
}

resource "aws_s3_object" "seed" {
  for_each     = local.seed_csv_by_dt
  bucket       = aws_s3_bucket.this["sor"].id
  key          = "transactions/dt=${each.key}/transactions.csv"
  content      = each.value
  content_type = "text/csv"
}

resource "aws_glue_catalog_table" "customers" {
  for_each      = local.databases
  name          = "customers"
  database_name = aws_glue_catalog_database.layer[each.key].name
  table_type    = "EXTERNAL_TABLE"

  parameters = merge(
    {
      EXTERNAL       = "TRUE"
      classification = each.key == "sor" ? "csv" : "parquet"
    },
    each.key == "sor" ? { "skip.header.line.count" = "1" } : {}
  )

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.this[each.key].bucket}/customers/"
    input_format  = each.key == "sor" ? local.csv_serde.input_format : local.parquet_serde.input_format
    output_format = each.key == "sor" ? local.csv_serde.output_format : local.parquet_serde.output_format

    ser_de_info {
      serialization_library = each.key == "sor" ? local.csv_serde.ser_de : local.parquet_serde.ser_de
      parameters            = each.key == "sor" ? local.csv_serde.parameters : local.parquet_serde.parameters
    }

    dynamic "columns" {
      for_each = local.customer_columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }

  partition_keys {
    name = "dt"
    type = "string"
  }
}

resource "aws_glue_partition" "customers" {
  for_each = {
    for pair in setproduct(local.layer_keys, local.dt_partitions) :
    "${pair[0]}-${pair[1]}" => {
      layer = pair[0]
      dt    = pair[1]
    }
  }

  database_name    = aws_glue_catalog_database.layer[each.value.layer].name
  table_name       = aws_glue_catalog_table.customers[each.value.layer].name
  partition_values = [each.value.dt]

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.this[each.value.layer].bucket}/customers/dt=${each.value.dt}/"
    input_format  = each.value.layer == "sor" ? local.csv_serde.input_format : local.parquet_serde.input_format
    output_format = each.value.layer == "sor" ? local.csv_serde.output_format : local.parquet_serde.output_format

    ser_de_info {
      serialization_library = each.value.layer == "sor" ? local.csv_serde.ser_de : local.parquet_serde.ser_de
      parameters            = each.value.layer == "sor" ? local.csv_serde.parameters : local.parquet_serde.parameters
    }

    dynamic "columns" {
      for_each = local.customer_columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
  }
}

resource "aws_s3_object" "seed_customers" {
  for_each     = local.customer_seed_csv_by_dt
  bucket       = aws_s3_bucket.this["sor"].id
  key          = "customers/dt=${each.key}/customers.csv"
  content      = each.value
  content_type = "text/csv"
}
