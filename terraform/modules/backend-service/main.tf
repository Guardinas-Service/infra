###############################################################################
# Backend service for Guardians-backend (Spring Boot).
#
# Compute choice: AWS App Runner (not ECS Fargate).
#   Why App Runner: single managed service — no ALB, target groups, task defs,
#   or cluster to run. It maps cleanly to the plan's "min 1 instance, no
#   scale-to-zero, ~0.5 vCPU/1GB" sizing and pulls straight from ECR. Fargate
#   would add an ALB + networking surface we don't need for a solo relaunch.
#
#   Tradeoff (see the security group section at the bottom): App Runner exposes a
#   PUBLIC endpoint that cannot sit behind a classic EC2 security group. So the
#   "restrict origin to Cloudflare IPs" requirement can't be enforced with an SG
#   on App Runner directly — it must be done at the Cloudflare edge (Access/WAF)
#   or by switching to Fargate+ALB. The SG below is provided as a ready building
#   block for that future ALB/Fargate path.
###############################################################################

data "aws_caller_identity" "current" {}

# ---------------------------------------------------------------------------
# ECR repository
# ---------------------------------------------------------------------------
resource "aws_ecr_repository" "backend" {
  name                 = "${var.name_prefix}-backend"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

# Keep only the most recent images to control storage cost.
resource "aws_ecr_lifecycle_policy" "backend" {
  repository = aws_ecr_repository.backend.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep last 10 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = { type = "expire" }
    }]
  })
}

# ---------------------------------------------------------------------------
# SSM parameters — backend config. Created with placeholder/empty values that
# the user fills in post-apply (or via a wrapper). Secrets are SecureString.
# The data-stores module feeds host/port/name; credentials are left blank.
# ---------------------------------------------------------------------------
locals {
  ssm_prefix = "/${var.name_prefix}/backend"

  plain_params = {
    DB_HOST    = var.db_host
    DB_PORT    = var.db_port
    DB_NAME    = var.db_name
    REDIS_HOST = var.redis_host
    REDIS_PORT = var.redis_port
  }

  secret_params = [
    "DB_USERNAME",
    "DB_PASSWORD",
    "REDIS_PASSWORD",
  ]
}

resource "aws_ssm_parameter" "plain" {
  for_each = local.plain_params

  name  = "${local.ssm_prefix}/${each.key}"
  type  = "String"
  # Empty host/port values are allowed; SSM requires a non-null value so we
  # substitute a placeholder when the upstream value is unknown/empty.
  value = each.value != "" ? each.value : "REPLACE_ME"

  lifecycle {
    # Let the user update values out-of-band without Terraform reverting them.
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "secret" {
  for_each = toset(local.secret_params)

  name  = "${local.ssm_prefix}/${each.key}"
  type  = "SecureString"
  value = "REPLACE_ME" # placeholder — set the real secret post-apply.

  lifecycle {
    ignore_changes = [value]
  }
}

# ---------------------------------------------------------------------------
# IAM: App Runner needs (1) an ECR access role to pull the image, and
# (2) an instance role to read the SSM parameters at runtime.
# ---------------------------------------------------------------------------
resource "aws_iam_role" "apprunner_ecr_access" {
  name = "${var.name_prefix}-apprunner-ecr"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "build.apprunner.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "apprunner_ecr_access" {
  role       = aws_iam_role.apprunner_ecr_access.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess"
}

resource "aws_iam_role" "apprunner_instance" {
  name = "${var.name_prefix}-apprunner-instance"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "tasks.apprunner.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "apprunner_ssm_read" {
  name = "${var.name_prefix}-apprunner-ssm-read"
  role = aws_iam_role.apprunner_instance.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameters", "ssm:GetParameter"]
        Resource = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${local.ssm_prefix}/*"
      },
      {
        # SecureString parameters use the default SSM KMS key.
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# App Runner auto scaling — min 1 (no scale-to-zero), low max cap.
# ---------------------------------------------------------------------------
resource "aws_apprunner_auto_scaling_configuration_version" "this" {
  auto_scaling_configuration_name = "${var.name_prefix}-asc"

  min_size        = var.min_instances
  max_size        = var.max_instances
  max_concurrency = 100
}

# ---------------------------------------------------------------------------
# App Runner service
# ---------------------------------------------------------------------------
resource "aws_apprunner_service" "backend" {
  service_name = "${var.name_prefix}-backend"

  source_configuration {
    authentication_configuration {
      access_role_arn = aws_iam_role.apprunner_ecr_access.arn
    }
    auto_deployments_enabled = false

    image_repository {
      image_identifier      = "${aws_ecr_repository.backend.repository_url}:${var.image_tag}"
      image_repository_type = "ECR"

      image_configuration {
        port = "8080" # Spring Boot listens on 8080 (see cloud-cluster manifests).

        runtime_environment_variables = merge(
          {
            AWS_REGION    = var.aws_region
            COOKIE_SESSION = "true"
          },
          { for k, v in local.plain_params : k => aws_ssm_parameter.plain[k].value }
        )

        # Secrets injected from SSM by ARN (App Runner resolves at runtime).
        runtime_environment_secrets = {
          for k in local.secret_params : k => aws_ssm_parameter.secret[k].arn
        }
      }
    }
  }

  instance_configuration {
    cpu               = var.cpu
    memory            = var.memory
    instance_role_arn = aws_iam_role.apprunner_instance.arn
  }

  auto_scaling_configuration_arn = aws_apprunner_auto_scaling_configuration_version.this.arn

  health_check_configuration {
    protocol = "HTTP"
    path     = "/actuator/health" # TODO: confirm the backend's health endpoint.
    interval = 10
    timeout  = 5
  }
}

# ---------------------------------------------------------------------------
# Cloudflare-IP-restricted security group (building block).
#
# NOTE: App Runner (above) CANNOT consume this SG — its public endpoint is not
# attachable to an EC2 SG. This resource exists for the future ALB/Fargate path
# where the backend origin should only accept traffic proxied by Cloudflare.
# It pulls Cloudflare's published ranges from the provider data source so the
# list stays current on re-apply, rather than hardcoding a snapshot.
# ---------------------------------------------------------------------------
data "cloudflare_ip_ranges" "cloudflare" {}

resource "aws_security_group" "cloudflare_origin" {
  name        = "${var.name_prefix}-cf-origin-sg"
  description = "Allow inbound 443 only from Cloudflare's published IP ranges"
  # TODO: set vpc_id when you attach this to an ALB/Fargate service in a VPC.
  # vpc_id = <target vpc id>

  ingress {
    description = "HTTPS from Cloudflare edge (IPv4)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = data.cloudflare_ip_ranges.cloudflare.ipv4_cidr_blocks
  }

  ingress {
    description      = "HTTPS from Cloudflare edge (IPv6)"
    from_port        = 443
    to_port          = 443
    protocol         = "tcp"
    ipv6_cidr_blocks = data.cloudflare_ip_ranges.cloudflare.ipv6_cidr_blocks
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.name_prefix}-cf-origin-sg" }
}
