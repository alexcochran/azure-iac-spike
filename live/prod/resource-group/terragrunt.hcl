#------------------------------------------------------------------------------
# Production Environment - Resource Group
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "${get_repo_root()}/modules/resource-group"
}

locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

dependency "naming" {
  config_path = "../naming"
  
  mock_outputs = {
    resource_group = "rg-shared-prd-eus-001"
    tags           = {}
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name     = dependency.naming.outputs.resource_group
  location = local.env_vars.locals.location
  tags     = local.env_vars.locals.tags
}
