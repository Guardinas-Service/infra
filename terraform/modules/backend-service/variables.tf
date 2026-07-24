variable "name_prefix" {
  description = "Prefix for resource names, e.g. guardians-prod."
  type        = string
}

variable "environment" {
  description = "Environment name (prod/dev)."
  type        = string
}

variable "aws_region" {
  description = "AWS region (used to build the ECR image identifier)."
  type        = string
}

variable "image_tag" {
  description = "Image tag to deploy from the ECR repo."
  type        = string
  default     = "latest"
}

variable "cpu" {
  description = "App Runner vCPU. Valid: 0.25/0.5/1/2/4 vCPU. Plan minimum ~0.5."
  type        = string
  default     = "0.5 vCPU"
}

variable "memory" {
  description = "App Runner memory. Plan minimum ~1 GB."
  type        = string
  default     = "1 GB"
}

variable "min_instances" {
  description = "Minimum provisioned instances. 1 = no scale-to-zero, per the plan."
  type        = number
  default     = 1
}

variable "max_instances" {
  description = "Maximum instances (fixed low cap; autoscaling deferred)."
  type        = number
  default     = 2
}

# --- Non-secret connection info passed in from the data-stores module -------
variable "db_host" {
  type    = string
  default = ""
}
variable "db_port" {
  type    = string
  default = "5432"
}
variable "db_name" {
  type    = string
  default = "guardian"
}
variable "redis_host" {
  type    = string
  default = ""
}
variable "redis_port" {
  type    = string
  default = "6379"
}
