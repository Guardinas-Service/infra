# Guardians — Terraform (cloud-only migration)

Infrastructure-as-code for the cost-optimized, cloud-only relaunch. Replaces the
on-prem + hybrid K8s stack (ArgoCD/Harbor/Vault/Jenkins/Rook-Ceph) with managed
services. **This is a first-draft skeleton — nothing here has been applied.**

## Layout

```
terraform/
  providers.tf      # provider + version constraints, S3 backend (partial)
  variables.tf      # shared inputs (domain, region, environment, ...)
  main.tf           # wires the modules together for one environment
  outputs.tf        # root outputs
  modules/
    k3s-cluster/    # VPC + EC2 K3s nodes (Calico CNI, Traefik) for wargames
    backend-service/# ECR + App Runner + SSM params + Cloudflare-IP SG block
    data-stores/    # Neon Postgres + Upstash Redis (free tier)
    dns/            # Cloudflare DNS records + Pages projects
    dev-access/     # Cloudflare Access IP allow-list for dev hosts (dev only)
  envs/
    prod/           # prod.tfvars + backend.hcl (separate state)
    dev/            # dev.tfvars  + backend.hcl (separate state)
```

## Usage (per environment — prod and dev keep separate state)

```bash
# Prod
terraform init  -backend-config=envs/prod/backend.hcl
terraform plan  -var-file=envs/prod/prod.tfvars
terraform apply -var-file=envs/prod/prod.tfvars

# Dev
terraform init  -reconfigure -backend-config=envs/dev/backend.hcl
terraform apply -var-file=envs/dev/dev.tfvars
```

## Provider credentials (env vars — never commit)

| Provider   | Env vars |
|------------|----------|
| aws        | `AWS_PROFILE` or `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` |
| cloudflare | `CLOUDFLARE_API_TOKEN` (scoped: DNS edit, Pages, Access) |
| neon       | `NEON_API_KEY` |
| upstash    | `UPSTASH_EMAIL`, `UPSTASH_API_KEY` |

## What you MUST fill in before this could ever apply

- Real `domain_name`, `cloudflare_zone_id`, `cloudflare_account_id` in the tfvars.
- An existing S3 state bucket + DynamoDB lock table (see `envs/*/backend.hcl`).
- Provider API tokens (table above) as env vars / CI secrets.
- `dev_allowed_ips` in `dev.tfvars` — your real source IP(s).
- SSM secret parameters (`DB_USERNAME`, `DB_PASSWORD`, `REDIS_PASSWORD`) are
  created with `REPLACE_ME` placeholders and `ignore_changes` — set the real
  values post-apply (console/CLI) without Terraform reverting them.
- Pin the Calico version in `modules/k3s-cluster/templates/server.sh.tftpl`.

## Accepted risk: dev IP restriction is Cloudflare-Access-only

App Runner's public endpoint can't be locked to Cloudflare's IPs with an AWS
Security Group (see `modules/backend-service/main.tf`). Reviewed 2026-07-24 and
deliberately accepted: for a solo relaunch, Cloudflare Access on `dev.<domain>`/
`dev-api.<domain>` is sufficient protection. The `cloudflare_origin` SG in
`backend-service` is kept as an unused building block in case this is later
revisited (e.g. if the App Runner URL ever leaks) by moving to Fargate+ALB.

## Known `# TODO: verify` spots (uncertain provider schemas)

Grep for `TODO: verify` — the main ones are the Neon/Upstash resource attributes,
`cloudflare_pages_project` / `cloudflare_pages_domain`, and the Cloudflare Access
resource names (v4 vs the `cloudflare_zero_trust_*` aliases).

## CI: `../.github/workflows/terraform.yml`

- Every PR touching `terraform/**` runs `fmt -check` + `validate` + `plan` for
  **both** dev and prod — plan-only, no credentials risk beyond read access.
- `apply` runs per-environment on push to the branch that owns that env's state
  (`dev` branch → dev apply, `main` → prod apply), each gated by a GitHub
  Environment (`terraform-dev` / `terraform-prod`) — create those under repo
  Settings → Environments and add required reviewers, otherwise pushes to
  `main`/`dev` will auto-apply real infrastructure changes with no human gate.
- Needs `secrets.AWS_TERRAFORM_ROLE_ARN` (OIDC role, bootstrapped by hand — see
  "What you MUST fill in" above) plus `CLOUDFLARE_API_TOKEN`, `NEON_API_KEY`,
  `UPSTASH_EMAIL`, `UPSTASH_API_KEY`.
