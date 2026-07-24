###############################################################################
# Root module — wires the child modules together for one environment.
#
# Each environment (prod/dev) is a separate `terraform init` with its own
# backend key + tfvars, so state is isolated. The `environment` variable flows
# into every module to keep resource names unique per env.
###############################################################################

locals {
  name_prefix = "guardians-${var.environment}"

  # Fully-qualified hostnames differ between prod and dev.
  # prod: api.<domain> / <domain>   dev: dev-api.<domain> / dev.<domain>
  app_host = var.environment == "prod" ? var.domain_name : "dev.${var.domain_name}"
  api_host = var.environment == "prod" ? "api.${var.domain_name}" : "dev-api.${var.domain_name}"
}

module "k3s_cluster" {
  source = "./modules/k3s-cluster"

  name_prefix   = local.name_prefix
  environment   = var.environment
  node_count    = var.k3s_node_count
  instance_type = var.k3s_instance_type
  ssh_key_name  = var.ssh_key_name
}

module "data_stores" {
  source = "./modules/data-stores"

  name_prefix = local.name_prefix
  environment = var.environment
}

module "backend_service" {
  source = "./modules/backend-service"

  name_prefix = local.name_prefix
  environment = var.environment
  aws_region  = var.aws_region
  image_tag   = var.backend_image_tag

  # Non-secret connection info sourced from the provisioned data stores.
  db_host    = module.data_stores.neon_host
  db_port    = module.data_stores.neon_port
  db_name    = module.data_stores.neon_database_name
  redis_host = module.data_stores.upstash_endpoint
  redis_port = module.data_stores.upstash_port
}

module "dns" {
  source = "./modules/dns"

  cloudflare_zone_id    = var.cloudflare_zone_id
  cloudflare_account_id = var.cloudflare_account_id
  domain_name           = var.domain_name
  environment           = var.environment
  app_host              = local.app_host
  api_host              = local.api_host

  # Origin the api.* record points at (App Runner default domain).
  backend_origin = module.backend_service.service_url
}

module "dev_access" {
  source = "./modules/dev-access"
  # Only meaningful for the dev environment; prod can still instantiate it with
  # an empty allow-list (which denies everyone) at no cost.
  count = var.environment == "dev" ? 1 : 0

  cloudflare_zone_id    = var.cloudflare_zone_id
  cloudflare_account_id = var.cloudflare_account_id
  domain_name           = var.domain_name
  app_host              = local.app_host
  api_host              = local.api_host
  allowed_ips           = var.dev_allowed_ips
}
