variable "vpc_cidr" {
  description = "CIDR block for the VPC, e.g. 10.10.10.0/24"
  type        = string
}

variable "environment" {
  description = "Environment name, e.g. dev/staging/prod"
  type        = string
}

variable "cluster_name" {
  description = "Used for tagging (EKS needs specific subnet tags to auto-discover them)"
  type        = string
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
}
