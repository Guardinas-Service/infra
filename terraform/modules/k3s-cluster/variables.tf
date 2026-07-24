variable "name_prefix" {
  description = "Prefix for resource names, e.g. guardians-prod."
  type        = string
}

variable "environment" {
  description = "Environment name (prod/dev)."
  type        = string
}

variable "node_count" {
  description = "Total K3s nodes: 1 server + (node_count-1) agents. Fixed size, no ASG."
  type        = number
  default     = 2
}

variable "instance_type" {
  description = "EC2 instance type for all K3s nodes."
  type        = string
  default     = "t3.medium"
}

variable "ssh_key_name" {
  description = "Existing EC2 key pair name for SSH. Empty string = none attached."
  type        = string
  default     = ""
}

variable "vpc_cidr" {
  description = "CIDR for the K3s VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR for the public subnet the nodes live in."
  type        = string
  default     = "10.20.1.0/24"
}

variable "cluster_cidr" {
  description = "Pod network CIDR passed to K3s and matched by Calico's IP pool."
  type        = string
  default     = "10.42.0.0/16"
}

variable "root_volume_size" {
  description = "Root EBS volume size (GiB) per node."
  type        = number
  default     = 30
}
