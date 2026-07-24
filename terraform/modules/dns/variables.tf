variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for the domain."
  type        = string
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID (for Pages projects)."
  type        = string
}

variable "domain_name" {
  description = "Root domain (apex)."
  type        = string
}

variable "environment" {
  description = "Environment name (prod/dev)."
  type        = string
}

variable "app_host" {
  description = "Frontend hostname for this env (apex for prod, dev.<domain> for dev)."
  type        = string
}

variable "api_host" {
  description = "Backend/API hostname for this env."
  type        = string
}

variable "backend_origin" {
  description = "Origin hostname the api.* record proxies to (App Runner default domain)."
  type        = string
}

variable "pages_prod_project_name" {
  description = "Cloudflare Pages project name for the production frontend."
  type        = string
  default     = "guardians-prod"
}

variable "pages_dev_project_name" {
  description = "Cloudflare Pages project name for the dev frontend."
  type        = string
  default     = "guardians-dev"
}
