###############################################################################
# Managed data stores: Neon (Postgres) + Upstash (Redis), free-tier sized.
#
# REQUIRES the user's own accounts + API tokens supplied to the providers:
#   - Neon:    NEON_API_KEY  (create at https://console.neon.tech, Account → API keys)
#   - Upstash: UPSTASH_EMAIL + UPSTASH_API_KEY (https://console.upstash.com Account → API)
# Wire these as GitHub Actions secrets / TF_VAR env, never commit them.
#
# TODO: verify resource/attribute names against the CURRENT provider docs before
# applying — the kislerdm/neon and upstash/upstash schemas change between minor
# versions. Registry:
#   https://registry.terraform.io/providers/kislerdm/neon/latest/docs
#   https://registry.terraform.io/providers/upstash/upstash/latest/docs
###############################################################################

# --- Neon Postgres --------------------------------------------------------
# A neon_project creates a default branch, database and role. Free tier allows
# a single project — "guardians-prod" / "guardians-dev" are obvious placeholders.
resource "neon_project" "this" {
  name                      = var.name_prefix # e.g. guardians-prod
  region_id                 = var.neon_region_id
  pg_version                = var.neon_pg_version
  history_retention_seconds = 86400 # 1 day — free-tier friendly.

  # TODO: verify these branch/endpoint auto-scaling fields exist in your provider
  # version; free tier caps compute at 0.25 CU.
  branch {
    name = "main"
  }
}

resource "neon_database" "app" {
  project_id = neon_project.this.id
  branch_id  = neon_project.this.default_branch_id
  name       = "guardian" # matches DB_NAME used by the backend today.
  owner_name = neon_project.this.database_user
}

# --- Upstash Redis --------------------------------------------------------
resource "upstash_redis_database" "this" {
  database_name = "${var.name_prefix}-redis"
  region        = var.upstash_region
  tls           = true
  eviction      = true # free-tier friendly: evict rather than error at cap.

  # TODO: verify field names (region vs primary_region/read_regions) against the
  # current upstash provider — the global vs regional schema differs.
}
