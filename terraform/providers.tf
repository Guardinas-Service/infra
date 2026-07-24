###############################################################################
# Provider & version constraints
#
# No credentials are hard-coded here. Providers read from the standard
# environment / shared-config sources:
#   - aws:        AWS_PROFILE / AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY, or
#                 an assumed role configured outside Terraform.
#   - cloudflare: CLOUDFLARE_API_TOKEN env var (scoped token).
#   - neon:       NEON_API_KEY env var.
#   - upstash:    UPSTASH_EMAIL / UPSTASH_API_KEY env vars.
#
# Pin these before a real apply; the ranges below are the last versions whose
# resource schemas this code was written against.
###############################################################################

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }

    # NOTE: Cloudflare provider v5 introduced large breaking schema changes
    # (resource renames, plural attributes). This module targets the stable v4
    # schema. If you upgrade to v5, revisit dns/ and dev-access/ resources.
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.40"
    }

    # Third-party community providers. Verify the resource schemas against the
    # current registry docs before applying — these drift between minor versions.
    neon = {
      source  = "kislerdm/neon"
      version = "~> 0.6"
    }

    upstash = {
      source  = "upstash/upstash"
      version = "~> 1.5"
    }
  }

  # Remote state backend is configured per-environment via `terraform init
  # -backend-config=envs/<env>/backend.hcl` so prod and dev keep separate state.
  # The partial block below is intentionally empty.
  backend "s3" {}
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "guardians"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

provider "cloudflare" {
  # Token is read from CLOUDFLARE_API_TOKEN. Do not set api_token here.
}

provider "neon" {
  # API key is read from NEON_API_KEY.
}

provider "upstash" {
  # email / api_key are read from UPSTASH_EMAIL and UPSTASH_API_KEY.
}
