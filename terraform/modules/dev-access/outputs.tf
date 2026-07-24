output "access_application_ids" {
  description = "Cloudflare Access application IDs keyed by host role (app/api)."
  value       = { for k, app in cloudflare_access_application.dev : k => app.id }
}

output "effective_allowed_ips" {
  description = "IP ranges actually applied to the Access policy (placeholder if none supplied)."
  value       = local.effective_ips
}
