output "load_balancer_arn" {
  description = "Application Load Balancer ARN"
  value       = aws_lb.main.arn
}

output "load_balancer_dns" {
  description = "Application Load Balancer DNS Name"
  value       = aws_lb.main.dns_name
}

output "production_target_group_arn" {
  description = "Production Target Group ARN"
  value       = aws_lb_target_group.production.arn
}

output "canary_target_group_arn" {
  description = "Canary Target Group ARN"
  value       = aws_lb_target_group.canary.arn
}

output "http_listener_arn" {
  description = "HTTP Listener ARN"
  value       = aws_lb_listener.http.arn
}
