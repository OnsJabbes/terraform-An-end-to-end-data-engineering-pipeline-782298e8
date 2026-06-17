output "random_suffix" {
  value = random_string.suffix.result
}

output "aws_region" {
  value = data.aws_region.current.name
}

output "scripts_bucket_name" {
  value = aws_s3_bucket.scripts.bucket
}

output "scripts_bucket_arn" {
  value = aws_s3_bucket.scripts.arn
}

output "scripts_bucket_regional_domain_name" {
  value = aws_s3_bucket.scripts.bucket_regional_domain_name
}

output "output_bucket_name" {
  value = aws_s3_bucket.output.bucket
}

output "output_bucket_arn" {
  value = aws_s3_bucket.output.arn
}

output "output_bucket_regional_domain_name" {
  value = aws_s3_bucket.output.bucket_regional_domain_name
}

output "glue_job_1_name" {
  value = aws_glue_job.glue_job_1.id
}

output "glue_job_1_arn" {
  value = aws_glue_job.glue_job_1.arn
}

output "glue_job_2_name" {
  value = aws_glue_job.glue_job_2.id
}

output "glue_job_2_arn" {
  value = aws_glue_job.glue_job_2.arn
}

output "glue_job_3_name" {
  value = aws_glue_job.glue_job_3.id
}

output "glue_job_3_arn" {
  value = aws_glue_job.glue_job_3.arn
}

output "glue_job_1_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_1_script.key}"
}

output "glue_job_2_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_2_script.key}"
}

output "glue_job_3_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_3_script.key}"
}

output "rds_address" {
  value = aws_db_instance.postgres.address
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "rds_port" {
  value = aws_db_instance.postgres.port
}

output "rds_db_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_password" {
  value     = var.rds_password
  sensitive = true
}

output "rds_arn" {
  value = aws_db_instance.postgres.arn
}

output "rds_id" {
  value = aws_db_instance.postgres.id
}
