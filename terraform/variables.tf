variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "project" {
  description = "Project name (used as prefix for resource names)"
  type        = string
  default     = "pr-preview"
}

variable "domain" {
  description = "Route53 managed domain"
  type        = string
  default     = "kz23szk.click"
}

variable "subdomain_prefix" {
  description = "Subdomain prefix (e.g. 'dev' → *.dev.kz23szk.click)"
  type        = string
  default     = "dev"
}

variable "mirage_token" {
  description = "Authentication token for mirage-ecs API (stored in SSM Parameter Store)"
  type        = string
  sensitive   = true
}

variable "github_repo" {
  description = "GitHub repository in 'owner/repo' format (used for OIDC role condition)"
  type        = string
  # Example: "kz23szk/pr-preview"
}

variable "mirage_ecs_image" {
  description = "mirage-ecs container image URI"
  type        = string
  default     = "ghcr.io/acidlemon/mirage-ecs:v2.2.3"
}
