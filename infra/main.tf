
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-an-end-to-end-data-engineering-pipeline-7mky0zp0"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-an-end-to-end-data-engineering-pipeline-7mky0zp0"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "random_string" "suffix" {
  length  = 18
  special = false
  upper   = false
}

resource "aws_s3_bucket" "scripts" {
  bucket        = "${var.scripts_bucket_base_name}-${random_string.suffix.result}"
  force_destroy = true

  tags = {
    Name = "${var.scripts_bucket_base_name}-${random_string.suffix.result}"
  }
}

resource "aws_s3_bucket" "output" {
  bucket        = "${var.output_bucket_base_name}-${random_string.suffix.result}"
  force_destroy = true

  tags = {
    Name = "${var.output_bucket_base_name}-${random_string.suffix.result}"
  }
}

resource "aws_s3_bucket_versioning" "scripts" {
  bucket = aws_s3_bucket.scripts.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "output" {
  bucket = aws_s3_bucket.output.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "scripts" {
  bucket = aws_s3_bucket.scripts.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "output" {
  bucket = aws_s3_bucket.output.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_iam_role" "glue" {
  name_prefix = "glue-role-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRole"
      Principal = {
        Service = "glue.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_security_group" "rds" {
  name        = "rds-sg-${random_string.suffix.result}"
  description = "Open PostgreSQL access for Glue testing"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "rds" {
  name       = "rds-subnet-group-${random_string.suffix.result}"
  subnet_ids = data.aws_subnets.default.ids
}

resource "aws_db_instance" "postgres" {
  identifier                      = "postgres-db-${random_string.suffix.result}"
  engine                          = "postgres"
  engine_version                  = "16.3"
  instance_class                  = var.rds_instance_class
  allocated_storage               = 20
  db_name                         = var.rds_db_name
  username                        = var.rds_username
  password                        = var.rds_password
  publicly_accessible             = true
  db_subnet_group_name            = aws_db_subnet_group.rds.name
  vpc_security_group_ids          = [aws_security_group.rds.id]
  skip_final_snapshot             = true
  deletion_protection             = false
  apply_immediately               = true
  auto_minor_version_upgrade      = true
  backup_retention_period         = 0
  storage_encrypted               = false
  multi_az                        = false
  performance_insights_enabled    = false
  copy_tags_to_snapshot           = false
  enabled_cloudwatch_logs_exports = []

  lifecycle {
    ignore_changes = [tags_all]
  }
}

locals {
  glue_scripts = {
    glue_job_1 = "scripts/glue-job-1.py"
    glue_job_2 = "scripts/glue-job-2.py"
    glue_job_3 = "scripts/glue-job-3.py"
  }
}

resource "aws_s3_object" "glue_job_1_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_scripts.glue_job_1
  content_type = "text/x-python"
  content      = <<-EOF
import sys
print("TEST script for Glue Job 1")
EOF
}

resource "aws_s3_object" "glue_job_2_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_scripts.glue_job_2
  content_type = "text/x-python"
  content      = <<-EOF
import sys
print("TEST script for Glue Job 2")
EOF
}

resource "aws_s3_object" "glue_job_3_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_scripts.glue_job_3
  content_type = "text/x-python"
  content      = <<-EOF
import sys
print("TEST script for Glue Job 3")
EOF
}

resource "aws_glue_job" "glue_job_1" {
  name         = "glue-job-1-${random_string.suffix.result}"
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_1_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.output.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.output.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.output.bucket
    "--RDS_HOST"                         = aws_db_instance.postgres.address
    "--RDS_PORT"                         = tostring(aws_db_instance.postgres.port)
    "--RDS_DATABASE"                     = aws_db_instance.postgres.db_name
    "--RDS_USERNAME"                     = aws_db_instance.postgres.username
    "--RDS_PASSWORD"                     = var.rds_password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_job_1_script,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin
  ]
}

resource "aws_glue_job" "glue_job_2" {
  name         = "glue-job-2-${random_string.suffix.result}"
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_2_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.output.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.output.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.output.bucket
    "--RDS_HOST"                         = aws_db_instance.postgres.address
    "--RDS_PORT"                         = tostring(aws_db_instance.postgres.port)
    "--RDS_DATABASE"                     = aws_db_instance.postgres.db_name
    "--RDS_USERNAME"                     = aws_db_instance.postgres.username
    "--RDS_PASSWORD"                     = var.rds_password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_job_2_script,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin
  ]
}

resource "aws_glue_job" "glue_job_3" {
  name         = "glue-job-3-${random_string.suffix.result}"
  role_arn     = aws_iam_role.glue.arn
  glue_version = "3.0"
  max_capacity = 0.0625
  max_retries  = 0
  timeout      = 60

  command {
    name            = "pythonshell"
    python_version  = "3.9"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job_3_script.key}"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.output.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.output.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.output.bucket
    "--RDS_HOST"                         = aws_db_instance.postgres.address
    "--RDS_PORT"                         = tostring(aws_db_instance.postgres.port)
    "--RDS_DATABASE"                     = aws_db_instance.postgres.db_name
    "--RDS_USERNAME"                     = aws_db_instance.postgres.username
    "--RDS_PASSWORD"                     = var.rds_password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }

  depends_on = [
    aws_s3_object.glue_job_3_script,
    aws_iam_role_policy_attachment.glue_service,
    aws_iam_role_policy_attachment.glue_admin
  ]
}
