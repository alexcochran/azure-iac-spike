#------------------------------------------------------------------------------
# Common Key Vault Configuration
# This is included by all environment-specific keyvault terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/keyvault"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment = local.env_vars.locals.environment
  tags        = local.env_vars.locals.tags
  
  # Production environments should enable purge protection
  purge_protection = local.environment == "prd" ? true : false
}

dependency "naming" {
  config_path = "../naming"
  
  mock_outputs = {
    key_vault        = "kv-shared-dev-eus-001"
    private_endpoint = "pep"
    tags             = {}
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

dependency "networking" {
  config_path = "../networking"
  
  mock_outputs = {
    private_endpoints_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-eus-001/providers/Microsoft.Network/virtualNetworks/vnet-shared-dev-eus-001/subnets/snet-private-endpoints"
    shared_services_subnet_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-eus-001/providers/Microsoft.Network/virtualNetworks/vnet-shared-dev-eus-001/subnets/snet-shared-services"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "log_analytics" {
  config_path = "../log-analytics"
  
  mock_outputs = {
    workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-eus-001/providers/Microsoft.OperationalInsights/workspaces/log-shared-dev-eus-001"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  resource_group_name   = dependency.resource_group.outputs.name
  location              = dependency.resource_group.outputs.location
  key_vault_name        = dependency.naming.outputs.key_vault
  private_endpoint_name = dependency.naming.outputs.private_endpoint
  
  tenant_id                 = get_env("ARM_TENANT_ID", "")
  sku_name                  = "standard"
  enable_rbac_authorization = true
  purge_protection_enabled  = local.purge_protection
  
  enable_private_endpoint    = true
  private_endpoint_subnet_id = dependency.networking.outputs.private_endpoints_subnet_id
  allowed_subnet_ids         = [dependency.networking.outputs.shared_services_subnet_id]
  
  log_analytics_workspace_id = dependency.log_analytics.outputs.workspace_id
  
  tags = local.tags
}
