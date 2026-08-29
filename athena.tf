resource "aws_athena_workgroup" "poc" {
  name          = local.athena_workgroup
  force_destroy = true

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = false

    result_configuration {
      output_location = "s3://${aws_s3_bucket.this["athena_results"].bucket}/"

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }
  }
}
