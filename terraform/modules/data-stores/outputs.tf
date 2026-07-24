###############################################################################
# Outputs consumed by backend-service (to populate SSM parameters).
# Attribute names are best-effort against the provider docs — see TODOs in
# main.tf and verify before apply.
###############################################################################

output "neon_host" {
  description = "Neon Postgres host."
  value       = neon_project.this.database_host
}

output "neon_port" {
  description = "Neon Postgres port (Postgres default)."
  value       = "5432"
}

output "neon_database_name" {
  description = "Application database name."
  value       = neon_database.app.name
}

output "neon_user" {
  description = "Neon database role/user."
  value       = neon_project.this.database_user
}

output "neon_password" {
  description = "Neon database password (sensitive)."
  value       = neon_project.this.database_password
  sensitive   = true
}

output "neon_connection_uri" {
  description = "Full Neon connection URI (sensitive)."
  value       = neon_project.this.connection_uri
  sensitive   = true
}

output "upstash_endpoint" {
  description = "Upstash Redis endpoint host."
  value       = upstash_redis_database.this.endpoint
}

output "upstash_port" {
  description = "Upstash Redis port."
  value       = upstash_redis_database.this.port
}

output "upstash_password" {
  description = "Upstash Redis password (sensitive)."
  value       = upstash_redis_database.this.password
  sensitive   = true
}
