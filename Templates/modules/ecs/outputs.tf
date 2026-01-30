output "cluster_name" {
  description = "ECS Cluster Name"
  value       = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ECS Cluster ARN"
  value       = aws_ecs_cluster.main.arn
}

output "production_service_name" {
  description = "Production Service Name"
  value       = aws_ecs_service.production.name
}

output "canary_service_name" {
  description = "Canary Service Name"
  value       = aws_ecs_service.canary.name
}

output "task_definition_arn" {
  description = "Task Definition ARN"
  value       = aws_ecs_task_definition.main.arn
}
