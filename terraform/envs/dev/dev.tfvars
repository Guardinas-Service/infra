# DEV variable values.
# Apply with:
#   terraform init -backend-config=envs/dev/backend.hcl
#   terraform apply -var-file=envs/dev/dev.tfvars

environment = "dev"
aws_region  = "ap-northeast-2"

# --- Domain / Cloudflare (fill in real values) ---
domain_name           = "도메인.com"       # TODO: real registered domain.
cloudflare_zone_id    = "REPLACE_ME_ZONE_ID"    # TODO: Cloudflare zone ID.
cloudflare_account_id = "REPLACE_ME_ACCOUNT_ID" # TODO: Cloudflare account ID.

# --- K3s wargame cluster (smaller for dev) ---
k3s_node_count    = 1
k3s_instance_type = "t3.small"
ssh_key_name      = ""

# --- Backend image ---
backend_image_tag = "dev"

# --- Cloudflare Access allow-list for dev.<domain> / dev-api.<domain> ---
# Empty => Access denies everyone until you add your real source IP(s).
dev_allowed_ips = [] # e.g. ["203.0.113.10/32"]
