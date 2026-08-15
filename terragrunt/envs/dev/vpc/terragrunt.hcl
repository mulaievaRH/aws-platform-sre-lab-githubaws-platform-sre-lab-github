# Deploy the VPC module for the dev environment.
# This is the Terragrunt equivalent of "terraform apply" scoped to just the VPC.

include "root" {
  path = find_in_parent_folders()
}

locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

# Point at the reusable Terraform module - the actual resources live there,
# this file just supplies the inputs for THIS environment.
terraform {
  source = "../../../../terraform/modules/vpc"
}

inputs = {
  vpc_cidr     = local.env_vars.locals.vpc_cidr
  environment  = local.env_vars.locals.environment
  cluster_name = local.env_vars.locals.cluster_name
}
