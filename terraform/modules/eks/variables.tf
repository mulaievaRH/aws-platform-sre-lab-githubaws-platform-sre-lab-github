variable "environment" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  description = "Worker nodes live in private subnets - no direct internet exposure"
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "Needed so the EKS control plane can create internet-facing load balancers"
  type        = list(string)
}

variable "node_instance_type" {
  type    = string
  default = "t3.medium"
}

variable "node_desired_size" {
  type    = number
  default = 2
}
