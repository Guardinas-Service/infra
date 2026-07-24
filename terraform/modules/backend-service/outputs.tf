output "ecr_repository_url" {
  description = "ECR repository URL for the backend image."
  value       = aws_ecr_repository.backend.repository_url
}

output "service_url" {
  description = "App Runner default public domain for the backend service."
  value       = aws_apprunner_service.backend.service_url
}

output "service_arn" {
  description = "App Runner service ARN."
  value       = aws_apprunner_service.backend.arn
}

output "cloudflare_origin_sg_id" {
  description = "Security group allowing only Cloudflare IPs (for a future ALB/Fargate origin)."
  value       = aws_security_group.cloudflare_origin.id
}
