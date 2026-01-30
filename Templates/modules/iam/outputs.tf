output "pipeline_role_arn" {
  description = "Pipeline Role ARN"
  value       = aws_iam_role.pipeline.arn
}

output "build_role_arn" {
  description = "Build Role ARN"
  value       = aws_iam_role.build.arn
}

output "traffic_shift_role_arn" {
  description = "Traffic Shift Lambda Role ARN"
  value       = aws_iam_role.traffic_shift.arn
}

output "task_execution_role_arn" {
  description = "ECS Task Execution Role ARN"
  value       = aws_iam_role.task_execution.arn
}

output "task_role_arn" {
  description = "Task Role ARN"
  value       = aws_iam_role.task.arn
}
