#------------------------------------------------------------------------------
# Production Environment - Naming Module
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "${get_repo_root()}/modules/naming"
}

locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

inputs = {
  workload    = local.env_vars.locals.workload
  environment = local.env_vars.locals.environment
  region      = local.env_vars.locals.location
  instance    = local.env_vars.locals.instance
  org_prefix  = local.env_vars.locals.org_prefix
}
