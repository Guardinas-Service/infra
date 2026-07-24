variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID."
  type        = string
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID."
  type        = string
}

variable "domain_name" {
  description = "Root domain."
  type        = string
}

variable "app_host" {
  description = "Dev frontend hostname to protect (dev.<domain>)."
  type        = string
}

variable "api_host" {
  description = "Dev API hostname to protect (dev-api.<domain>)."
  type        = string
}

variable "allowed_ips" {
  description = <<-EOT
    List of CIDR ranges allowed through Cloudflare Access. Empty list => the
    policy matches no IPs, so Access denies everyone (safe default until the user
    fills in their real source IP, e.g. ["203.0.113.10/32"]).
  EOT
  type        = list(string)
  default     = []
}

variable "session_duration" {
  description = "Access session duration."
  type        = string
  default     = "24h"
}
