output "app_record_hostname" {
  description = "Frontend hostname managed by this module."
  value       = cloudflare_record.app.hostname
}

output "api_record_hostname" {
  description = "API hostname managed by this module."
  value       = cloudflare_record.api.hostname
}

output "pages_project_name" {
  description = "Cloudflare Pages project name for this environment."
  value       = cloudflare_pages_project.frontend.name
}

output "pages_subdomain" {
  description = "Default *.pages.dev subdomain for the Pages project."
  value       = cloudflare_pages_project.frontend.subdomain
}
