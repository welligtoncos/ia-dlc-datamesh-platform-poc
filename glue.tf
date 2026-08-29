resource "aws_s3_object" "job_script" {
  bucket       = aws_s3_bucket.this["sor"].id
  key          = "scripts/mesh_job.py"
  source       = "${path.module}/scripts/mesh_job.py"
  etag         = filemd5("${path.module}/scripts/mesh_job.py")
  content_type = "text/x-python"
}

resource "aws_glue_job" "mesh" {
  name              = local.job_name
  role_arn          = var.glue_role_arn
  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2
  timeout           = 20
  max_retries       = 0

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://${aws_s3_bucket.this["sor"].bucket}/${aws_s3_object.job_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--SOR_BUCKET"                       = aws_s3_bucket.this["sor"].bucket
    "--SOT_BUCKET"                       = aws_s3_bucket.this["sot"].bucket
    "--SPEC_BUCKET"                      = aws_s3_bucket.this["spec"].bucket
    "--DT_PARTITIONS"                    = join(",", local.dt_partitions)
  }

  execution_property {
    max_concurrent_runs = 1
  }

  depends_on = [aws_s3_object.job_script]
}
