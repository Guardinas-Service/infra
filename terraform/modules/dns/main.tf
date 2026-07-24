###############################################################################
# Cloudflare DNS + Pages for one environment.
#
# This module is instantiated once per environment, and only manages the records
# for THAT environment, so prod and dev applies never fight over the same record:
#   prod: <apex>, www.<apex>, api.<apex>
#   dev:  dev.<apex>, dev-api.<apex>
#
# All records are PROXIED (orange cloud) so Cloudflare terminates TLS and fronts
# the origin. Frontend hosts point at Cloudflare Pages; API hosts CNAME to the
# App Runner origin.
###############################################################################

locals {
  is_prod = var.environment == "prod"

  pages_project_name = local.is_prod ? var.pages_prod_project_name : var.pages_dev_project_name
  # Cloudflare Pages serves each project at <project>.pages.dev.
  pages_origin = "${local.pages_project_name}.pages.dev"
}

# --- Frontend host -> Cloudflare Pages ------------------------------------
resource "cloudflare_record" "app" {
  zone_id = var.cloudflare_zone_id
  name    = var.app_host # apex or dev.<domain>
  type    = "CNAME"
  content = local.pages_origin
  proxied = true
  comment = "Frontend (${var.environment}) -> Cloudflare Pages"
}

# www -> apex, prod only.
resource "cloudflare_record" "www" {
  count = local.is_prod ? 1 : 0

  zone_id = var.cloudflare_zone_id
  name    = "www.${var.domain_name}"
  type    = "CNAME"
  content = var.domain_name
  proxied = true
  comment = "www -> apex"
}

# --- API host -> backend origin (App Runner) ------------------------------
resource "cloudflare_record" "api" {
  zone_id = var.cloudflare_zone_id
  name    = var.api_host
  type    = "CNAME"
  content = var.backend_origin
  proxied = true
  comment = "API (${var.environment}) -> App Runner origin"
}

# --- Cloudflare Pages project ---------------------------------------------
# TODO: verify this resource schema against the current cloudflare provider docs
# (registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/pages_project).
# The build_config / source blocks differ between provider versions; the block
# below targets the v4 direct-upload style. Adjust source{} if you wire a Git repo.
resource "cloudflare_pages_project" "frontend" {
  account_id        = var.cloudflare_account_id
  name              = local.pages_project_name
  production_branch = local.is_prod ? "main" : "dev"

  # Direct-upload project (CI pushes built assets via wrangler). If instead you
  # connect a GitHub repo, replace this with a source { type = "github" ... } block.
  # deployment_configs left at provider defaults for a first draft.
}

# Bind the custom hostname to the Pages project (proxied record above handles DNS,
# this attaches the domain inside Pages so certs/routing resolve).
# TODO: verify cloudflare_pages_domain argument names in your provider version.
resource "cloudflare_pages_domain" "app" {
  account_id   = var.cloudflare_account_id
  project_name = cloudflare_pages_project.frontend.name
  domain       = var.app_host
}
