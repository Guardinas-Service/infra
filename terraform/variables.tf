###############################################################################
# Shared input variables (root module)
#
# Anything account-, domain-, or secret-specific is a variable with an obvious
# placeholder default (or NO default, forcing the user to supply it). Never put
# real account IDs, zone IDs, ARNs, or IPs here.
###############################################################################

variable "environment" {
  description = "Deployment environment name. Drives resource naming and tags."
  type        = string
  # No default: each env sets this in its tfvars (prod / dev).
  validation {
    condition     = contains(["prod", "dev"], var.environment)
    error_message = "environment must be one of: prod, dev."
  }
}

variable "aws_region" {
  description = "AWS region for all AWS resources."
  type        = string
  default     = "ap-northeast-2" # Seoul — matches the existing on-prem/cloud setup.
}

variable "domain_name" {
  description = "Root domain served through Cloudflare. Placeholder default."
  type        = string
  default     = "도메인.com" # TODO: replace with the real registered domain.
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for domain_name. No default — supply via tfvars."
  type        = string
  # Example shape only: a 32-char hex string. Do NOT commit a real value.
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID (needed for Pages + Access resources)."
  type        = string
}

variable "dev_allowed_ips" {
  description = <<-EOT
    IP ranges (CIDR) allowed to reach the dev hosts via Cloudflare Access.
    Empty by default — the user fills in their real source IP(s), e.g.
    ["203.0.113.10/32"]. An empty list produces an Access app that denies all,
    which is a safe default.
  EOT
  type        = list(string)
  default     = []
}

variable "ssh_key_name" {
  description = "Name of an existing EC2 key pair for SSH into the K3s nodes. Empty = no SSH key attached."
  type        = string
  default     = ""
}

variable "k3s_node_count" {
  description = "Number of K3s nodes (1 server + N-1 agents). Fixed size — no autoscaling per the plan."
  type        = number
  default     = 2
  validation {
    condition     = var.k3s_node_count >= 1 && var.k3s_node_count <= 5
    error_message = "k3s_node_count must be between 1 and 5 for this fixed-size cluster."
  }
}

variable "k3s_instance_type" {
  description = "EC2 instance type for K3s nodes."
  type        = string
  default     = "t3.medium"
}

variable "backend_image_tag" {
  description = "Container image tag for the backend service (pushed to the ECR repo created here)."
  type        = string
  default     = "latest"
}
