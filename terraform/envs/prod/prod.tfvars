# PROD variable values.
# Apply with:
#   terraform init -backend-config=envs/prod/backend.hcl
#   terraform apply -var-file=envs/prod/prod.tfvars

environment = "prod"
aws_region  = "ap-northeast-2"

# --- Domain / Cloudflare (fill in real values) ---
domain_name           = "도메인.com"       # TODO: real registered domain.
cloudflare_zone_id    = "REPLACE_ME_ZONE_ID"    # TODO: Cloudflare zone ID.
cloudflare_account_id = "REPLACE_ME_ACCOUNT_ID" # TODO: Cloudflare account ID.

# --- K3s wargame cluster ---
k3s_node_count    = 2
k3s_instance_type = "t3.medium"
ssh_key_name      = "" # e.g. "guardians-admin" — an existing EC2 key pair.

# --- Backend image ---
backend_image_tag = "latest"

# dev_allowed_ips is unused in prod (dev-access module is dev-only).
