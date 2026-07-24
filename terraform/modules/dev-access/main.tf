###############################################################################
# Cloudflare Access — lock the dev hosts (dev.<domain>, dev-api.<domain>) behind
# an IP allow-list so only the developer's own network can reach them.
#
# NOTE: v4 provider resource names used here. Newer provider versions expose the
# same resources under `cloudflare_zero_trust_access_application` /
# `cloudflare_zero_trust_access_policy` aliases — rename if you upgrade.
###############################################################################

locals {
  # An empty allow-list must not produce an empty IP include (the API rejects it)
  # and must not accidentally allow everyone. Fall back to TEST-NET-1
  # (192.0.2.0/24, RFC 5737 documentation range) which no real client uses, so
  # Access effectively denies all until the user supplies real CIDRs.
  effective_ips = length(var.allowed_ips) > 0 ? var.allowed_ips : ["192.0.2.0/24"]

  protected_hosts = {
    app = var.app_host
    api = var.api_host
  }
}

resource "cloudflare_access_application" "dev" {
  for_each = local.protected_hosts

  zone_id          = var.cloudflare_zone_id
  name             = "guardians-dev-${each.key}"
  domain           = each.value
  session_duration = var.session_duration
  type             = "self_hosted"
}

resource "cloudflare_access_policy" "ip_allowlist" {
  for_each = local.protected_hosts

  application_id = cloudflare_access_application.dev[each.key].id
  zone_id        = var.cloudflare_zone_id
  name           = "allow-dev-ips-${each.key}"
  precedence     = 1
  decision       = "allow"

  include {
    ip = local.effective_ips
  }
}
