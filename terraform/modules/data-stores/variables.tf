variable "name_prefix" {
  description = "Prefix for resource names, e.g. guardians-prod."
  type        = string
}

variable "environment" {
  description = "Environment name (prod/dev)."
  type        = string
}

variable "neon_region_id" {
  description = "Neon region ID. See https://neon.tech/docs for valid values (e.g. aws-ap-southeast-1)."
  type        = string
  default     = "aws-ap-southeast-1"
}

variable "neon_pg_version" {
  description = "Postgres major version for the Neon project."
  type        = number
  default     = 16
}

variable "upstash_region" {
  description = "Upstash Redis region (e.g. ap-northeast-1, global)."
  type        = string
  default     = "ap-northeast-1"
}
