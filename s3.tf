resource "aws_s3_bucket" "this" {
  for_each      = local.buckets
  bucket        = each.value
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each = aws_s3_bucket.this

  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Athena/LF le via service-linked role (nao via glue/analytics). Sem isto: ListBucket 403.
resource "aws_s3_bucket_policy" "lf_service" {
  for_each = aws_s3_bucket.this
  bucket   = each.value.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid    = "LakeFormationServiceList"
          Effect = "Allow"
          Principal = {
            AWS = local.lf_service_role_arn
          }
          Action = [
            "s3:ListBucket",
            "s3:GetBucketLocation",
          ]
          Resource = each.value.arn
        },
        {
          Sid    = "LakeFormationServiceRead"
          Effect = "Allow"
          Principal = {
            AWS = local.lf_service_role_arn
          }
          Action = [
            "s3:GetObject",
            "s3:GetObjectVersion",
          ]
          Resource = "${each.value.arn}/*"
        },
      ],
      each.key == "athena_results" ? [
        {
          Sid    = "LakeFormationServiceResultsWrite"
          Effect = "Allow"
          Principal = {
            AWS = local.lf_service_role_arn
          }
          Action = [
            "s3:PutObject",
            "s3:AbortMultipartUpload",
          ]
          Resource = "${each.value.arn}/*"
        },
      ] : []
    )
  })

  depends_on = [aws_s3_bucket_public_access_block.this]
}
