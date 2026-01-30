variable "aws_region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z][-a-zA-Z0-9]*$", var.project_name))
    error_message = "Must begin with a letter and contain only alphanumeric characters and hyphens."
  }
}

variable "environment" {
  description = "Environment tag value"
  type        = string
  default     = "DEV"
}

variable "my_assets_bucket_name" {
  description = "Assets bucket name"
  type        = string
  default     = ""
}

variable "my_assets_bucket_prefix" {
  description = "Assets bucket prefix"
  type        = string
  default     = ""
}

variable "template_bucket" {
  description = "S3 bucket containing nested stack templates (kept for reference, not used in Terraform)"
  type        = string
  default     = ""
}
