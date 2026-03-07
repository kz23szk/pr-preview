output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_alb.main.dns_name
}

output "mirage_ecs_url" {
  description = "mirage-ecs Web UI URL"
  value       = "https://mirage.${var.subdomain_prefix}.${var.domain}"
}

output "ecr_repository_url" {
  description = "ECR repository URL for the preview web server"
  value       = aws_ecr_repository.web.repository_url
}

output "github_actions_role_arn" {
  description = "IAM Role ARN for GitHub Actions (set as AWS_ROLE_ARN secret)"
  value       = aws_iam_role.github_actions.arn
}

output "preview_task_definition_family" {
  description = "Base ECS task definition family (set as ECS_TASK_DEFINITION_FAMILY secret)"
  value       = aws_ecs_task_definition.preview_web.family
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "preview_task_sg_id" {
  description = "Security group ID for preview web tasks"
  value       = aws_security_group.preview_task.id
}

output "preview_api_task_sg_id" {
  description = "Security group ID for preview API tasks"
  value       = aws_security_group.preview_api_task.id
}

output "internal_alb_listener_arn" {
  description = "Internal ALB HTTP listener ARN (GHA creates PR-specific rules)"
  value       = aws_alb_listener.internal_http.arn
}

output "internal_alb_vpc_id" {
  description = "VPC ID for creating target groups"
  value       = aws_vpc.main.id
}

output "ecr_api_repository_url" {
  description = "ECR repository URL for the preview API server"
  value       = aws_ecr_repository.api.repository_url
}

output "preview_api_task_definition_family" {
  description = "Base ECS task definition family for API"
  value       = aws_ecs_task_definition.preview_api.family
}
