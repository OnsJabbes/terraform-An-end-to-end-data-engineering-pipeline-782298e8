variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "scripts_bucket_base_name" {
  type    = string
  default = "scripts-bucket"
}

variable "output_bucket_base_name" {
  type    = string
  default = "output-bucket"
}

variable "rds_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "rds_db_name" {
  type    = string
  default = "analyticsdb"
}

variable "rds_username" {
  type    = string
  default = "postgresadmin"
}

variable "rds_password" {
  type      = string
  sensitive = true
}
