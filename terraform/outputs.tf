###############################################################################
# Root outputs
###############################################################################

output "k3s_server_public_ip" {
  description = "Public IP of the K3s server node (for kubeconfig / SSH)."
  value       = module.k3s_cluster.server_public_ip
}

output "k3s_join_token_ssm_path" {
  description = "SSM Parameter Store path holding the K3s node-join token (SecureString)."
  value       = module.k3s_cluster.join_token_ssm_path
}

output "backend_ecr_repository_url" {
  description = "ECR repository URL to push the guardians-backend image to."
  value       = module.backend_service.ecr_repository_url
}

output "backend_service_url" {
  description = "Public URL of the backend service (App Runner default domain)."
  value       = module.backend_service.service_url
}

output "app_host" {
  description = "Public app hostname for this environment."
  value       = local.app_host
}

output "api_host" {
  description = "Public API hostname for this environment."
  value       = local.api_host
}

output "neon_connection_uri" {
  description = "Neon Postgres connection URI (sensitive)."
  value       = module.data_stores.neon_connection_uri
  sensitive   = true
}

output "upstash_redis_endpoint" {
  description = "Upstash Redis endpoint host."
  value       = module.data_stores.upstash_endpoint
}
