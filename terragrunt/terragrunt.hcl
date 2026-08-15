# Root terragrunt.hcl
#
# Every environment's terragrunt.hcl "includes" this file, so the S3 backend
# and AWS provider config only need to be written ONCE, not copy-pasted into
# every environment folder. This is Terragrunt's main reason for existing.

locals {
  # Read account/region settings that differ per environment
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  aws_region  = local.env_vars.locals.aws_region
  environment = local.env_vars.locals.environment
}

# Remote state: every module's .tfstate file lives in S3, with a DynamoDB
# table used as a distributed lock so two people (or two CI pipelines)
# can't apply at the same time and corrupt state.
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite"
  }
  config = {
    bucket         = "mariana-lab-tfstate-v1"   
    key            = "${local.environment}/${path_relative_to_include()}/terraform.tfstate"
    region         = local.aws_region
    encrypt        = true
    dynamodb_table = "mariana-lab-terraform-locks"   
  }
}

# Auto-generates the AWS provider block for every module, so it doesn't
# need to be repeated in each terraform/modules/*/main.tf
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite"
  contents  = <<EOF
provider "aws" {
  region = "${local.aws_region}"
  default_tags {
    tags = {
      ManagedBy   = "terragrunt"
      Environment = "${local.environment}"
      Project     = "platform-sre-lab"
    }
  }
}
EOF
}
