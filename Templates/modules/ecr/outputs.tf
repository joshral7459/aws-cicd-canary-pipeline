output "repository_name" {
  description = "ECR Repository Name"
  value       = aws_ecr_repository.main.name
}

output "repository_uri" {
  description = "ECR Repository URI"
  value       = aws_ecr_repository.main.repository_url
}
