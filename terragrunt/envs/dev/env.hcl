# Values specific to the "dev" environment.
# A "staging" or "prod" folder next to this one would have its own env.hcl
# with different values (e.g. bigger instance types, different VPC CIDR),
# while reusing the exact same terraform modules.

locals {
  environment  = "dev"
  aws_region   = "eu-central-1"          # Frankfurt - closest region to CZ
  vpc_cidr     = "10.10.10.0/24"          # same CIDR you designed by hand on Day 2!
  cluster_name = "platform-lab-dev"
}
