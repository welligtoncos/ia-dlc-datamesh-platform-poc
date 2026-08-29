resource "aws_lakeformation_resource" "layer" {
  for_each = toset(local.layer_keys)
  arn      = aws_s3_bucket.this[each.key].arn
}

resource "aws_lakeformation_resource" "results" {
  arn = aws_s3_bucket.this["athena_results"].arn
}

resource "aws_lakeformation_permissions" "glue_location" {
  for_each    = aws_lakeformation_resource.layer
  principal   = var.glue_role_arn
  permissions = ["DATA_LOCATION_ACCESS"]

  data_location {
    arn = each.value.arn
  }
}

resource "aws_lakeformation_permissions" "analytics_location_layer" {
  for_each    = aws_lakeformation_resource.layer
  principal   = var.analytics_role_arn
  permissions = ["DATA_LOCATION_ACCESS"]

  data_location {
    arn = each.value.arn
  }
}

resource "aws_lakeformation_permissions" "analytics_location_results" {
  principal   = var.analytics_role_arn
  permissions = ["DATA_LOCATION_ACCESS"]

  data_location {
    arn = aws_lakeformation_resource.results.arn
  }
}

resource "aws_lakeformation_permissions" "glue_database" {
  for_each    = aws_glue_catalog_database.layer
  principal   = var.glue_role_arn
  permissions = ["DESCRIBE"]

  database {
    name = each.value.name
  }
}

resource "aws_lakeformation_permissions" "analytics_database" {
  for_each    = aws_glue_catalog_database.layer
  principal   = var.analytics_role_arn
  permissions = ["DESCRIBE"]

  database {
    name = each.value.name
  }
}

resource "aws_lakeformation_permissions" "glue_table" {
  for_each    = aws_glue_catalog_table.transactions
  principal   = var.glue_role_arn
  permissions = ["SELECT", "INSERT", "DESCRIBE"]

  table {
    database_name = each.value.database_name
    name          = each.value.name
  }
}

resource "aws_lakeformation_permissions" "analytics_table" {
  for_each    = aws_glue_catalog_table.transactions
  principal   = var.analytics_role_arn
  permissions = ["SELECT", "DESCRIBE"]

  table {
    database_name = each.value.database_name
    name          = each.value.name
  }
}

resource "aws_lakeformation_permissions" "glue_table_customers" {
  for_each    = aws_glue_catalog_table.customers
  principal   = var.glue_role_arn
  permissions = ["SELECT", "INSERT", "DESCRIBE"]

  table {
    database_name = each.value.database_name
    name          = each.value.name
  }
}

resource "aws_lakeformation_permissions" "analytics_table_customers" {
  for_each    = aws_glue_catalog_table.customers
  principal   = var.analytics_role_arn
  permissions = ["SELECT", "DESCRIBE"]

  table {
    database_name = each.value.database_name
    name          = each.value.name
  }
}
