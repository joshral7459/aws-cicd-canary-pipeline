variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment tag value"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "ecs_security_group_id" {
  description = "Security Group ID for ECS Tasks"
  type        = string
}

variable "production_target_group_arn" {
  description = "Production Target Group ARN"
  type        = string
}

variable "canary_target_group_arn" {
  description = "Canary Target Group ARN"
  type        = string
}

variable "public_subnet_1_id" {
  description = "Public Subnet 1 ID"
  type        = string
}

variable "public_subnet_2_id" {
  description = "Public Subnet 2 ID"
  type        = string
}

variable "task_execution_role_arn" {
  description = "ECS Task Execution Role ARN"
  type        = string
}

variable "task_role_arn" {
  description = "ECS Task Role ARN"
  type        = string
}
