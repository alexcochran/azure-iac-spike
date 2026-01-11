#------------------------------------------------------------------------------
# Common Storage Configuration
# This is included by all environment-specific storage terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/storage"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment = local.env_vars.locals.environment
  tags        = local.env_vars.locals.tags
  
  # Production uses GRS, other environments use LRS for cost savings
  replication_type = local.environment == "prd" ? "GRS" : "LRS"
}

dependency "naming" {
  config_path = "../naming"
  
  mock_outputs = {
    storage_account  = "stcorpshareddeveus001"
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
  storage_account_name  = dependency.naming.outputs.storage_account
  private_endpoint_name = dependency.naming.outputs.private_endpoint
  
  account_tier             = "Standard"
  account_replication_type = local.replication_type
  
  enable_private_endpoint    = true
  private_endpoint_subnet_id = dependency.networking.outputs.private_endpoints_subnet_id
  allowed_subnet_ids         = [dependency.networking.outputs.shared_services_subnet_id]
  
  containers = {
    "logs"        = { access_type = "private" }
    "diagnostics" = { access_type = "private" }
    "backups"     = { access_type = "private" }
    "scripts"     = { access_type = "private" }
  }
  
  log_analytics_workspace_id = dependency.log_analytics.outputs.workspace_id
  
  tags = local.tags
}
