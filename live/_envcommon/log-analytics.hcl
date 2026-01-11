#------------------------------------------------------------------------------
# Common Log Analytics Configuration
# This is included by all environment-specific log-analytics terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/log-analytics"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment        = local.env_vars.locals.environment
  log_retention_days = local.env_vars.locals.log_retention_days
  tags               = local.env_vars.locals.tags
}

dependency "naming" {
  config_path = "../naming"
  
  mock_outputs = {
    log_analytics_workspace = "log-shared-dev-eus-001"
    automation_account      = "aa-shared-dev-eus-001"
    tags                    = {}
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "resource_group" {
  config_path = "../resource-group"
  
  mock_outputs = {
    name     = "rg-shared-dev-eus-001"
    location = "eastus"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  resource_group_name     = dependency.resource_group.outputs.name
  location                = dependency.resource_group.outputs.location
  workspace_name          = dependency.naming.outputs.log_analytics_workspace
  automation_account_name = dependency.naming.outputs.automation_account
  
  sku               = "PerGB2018"
  retention_in_days = local.log_retention_days
  
  enable_solutions = [
    "SecurityCenterFree",
    "AzureActivity",
    "ChangeTracking",
    "Updates"
  ]
  
  enable_automation_account = true
  
  tags = local.tags
}
