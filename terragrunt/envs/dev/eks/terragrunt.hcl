# Deploy the EKS module for the dev environment.
# Notice the "dependency" block below - this is Terragrunt's way of saying
# "don't even try to run this until the VPC module has applied successfully,
# and pull its outputs (subnet IDs etc.) in automatically."

include "root" {
  path = find_in_parent_folders()
}

locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

terraform {
  source = "../../../../terraform/modules/eks"
}

dependency "vpc" {
  config_path = "../vpc"

  # Lets you run `terragrunt plan` on this module alone (e.g. before the VPC
  # has ever been applied) using fake placeholder outputs, instead of failing.
  mock_outputs = {
    vpc_id             = "vpc-00000000000000000"
    private_subnet_ids = ["subnet-00000000000000000", "subnet-00000000000000001"]
    public_subnet_ids  = ["subnet-00000000000000002", "subnet-00000000000000003"]
  }
  mock_outputs_allowed_terraform_commands = ["plan", "validate"]
}

inputs = {
  environment         = local.env_vars.locals.environment
  cluster_name        = local.env_vars.locals.cluster_name
  vpc_id              = dependency.vpc.outputs.vpc_id
  private_subnet_ids  = dependency.vpc.outputs.private_subnet_ids
  public_subnet_ids   = dependency.vpc.outputs.public_subnet_ids
}
