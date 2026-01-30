output "load_balancer_dns" {
  description = "Application Load Balancer DNS Name"
  value       = module.alb.load_balancer_dns
}

output "ecr_repository_uri" {
  description = "ECR Repository URI"
  value       = module.ecr.repository_uri
}

output "ecs_cluster_name" {
  description = "ECS Cluster Name"
  value       = module.ecs.cluster_name
}

output "production_service_name" {
  description = "Production Service Name"
  value       = module.ecs.production_service_name
}

output "canary_service_name" {
  description = "Canary Service Name"
  value       = module.ecs.canary_service_name
}

output "task_role_arn" {
  description = "Task Role ARN"
  value       = module.iam.task_role_arn
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.network.vpc_id
}

output "public_subnet_1_id" {
  description = "Public Subnet 1 ID"
  value       = module.network.public_subnet_1_id
}

output "public_subnet_2_id" {
  description = "Public Subnet 2 ID"
  value       = module.network.public_subnet_2_id
}

output "alb_security_group_id" {
  description = "ALB Security Group ID"
  value       = module.security.alb_security_group_id
}

output "ecs_security_group_id" {
  description = "ECS Security Group ID"
  value       = module.security.ecs_security_group_id
}
