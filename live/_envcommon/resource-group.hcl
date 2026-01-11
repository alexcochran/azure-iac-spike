#------------------------------------------------------------------------------
# Common Resource Group Configuration
# This is included by all environment-specific resource group terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/naming"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment = local.env_vars.locals.environment
  location    = local.env_vars.locals.location
  org_prefix  = local.env_vars.locals.org_prefix
  workload    = local.env_vars.locals.workload
  instance    = local.env_vars.locals.instance
  tags        = local.env_vars.locals.tags
}

inputs = {
  workload    = local.workload
  environment = local.environment
  region      = local.location
  instance    = local.instance
  org_prefix  = local.org_prefix
}
