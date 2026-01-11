#------------------------------------------------------------------------------
# Common Policy Configuration
# This is included by all environment-specific policy terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/policy"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment = local.env_vars.locals.environment
  
  # Production environments should be stricter
  deny_public_ip = local.environment == "prd" ? true : false
}

inputs = {
  subscription_id = get_env("ARM_SUBSCRIPTION_ID", "")
  
  allowed_locations = ["eastus", "eastus2", "westus", "westus2", "centralus"]
  
  allowed_vm_skus = [
    "Standard_B1s",
    "Standard_B1ms",
    "Standard_B2s",
    "Standard_B2ms",
    "Standard_D2s_v3",
    "Standard_D2s_v4",
    "Standard_D2s_v5"
  ]
  
  required_tags = ["Environment", "Owner", "CostCenter"]
  
  enforce_https_storage = true
  enforce_tls_12        = true
  deny_public_ip        = local.deny_public_ip
}
