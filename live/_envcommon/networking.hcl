#------------------------------------------------------------------------------
# Common Networking Configuration
# This is included by all environment-specific networking terragrunt.hcl files
#------------------------------------------------------------------------------

terraform {
  source = "${get_repo_root()}/modules/networking"
}

locals {
  # Load environment variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  environment        = local.env_vars.locals.environment
  location           = local.env_vars.locals.location
  org_prefix         = local.env_vars.locals.org_prefix
  enable_bastion     = local.env_vars.locals.enable_bastion
  enable_firewall    = local.env_vars.locals.enable_firewall
  enable_nat_gateway = local.env_vars.locals.enable_nat_gateway
  tags               = local.env_vars.locals.tags
}

dependency "naming" {
  config_path = "../naming"
  
  mock_outputs = {
    resource_group         = "rg-shared-dev-eus-001"
    virtual_network        = "vnet-shared-dev-eus-001"
    network_security_group = "nsg-shared-dev-eus-001"
    route_table            = "rt-shared-dev-eus-001"
    bastion                = "bas-shared-dev-eus-001"
    firewall               = "afw-shared-dev-eus-001"
    firewall_policy        = "afwp-shared-dev-eus-001"
    nat_gateway            = "ng-shared-dev-eus-001"
    public_ip              = "pip-shared-dev-eus-001"
    tags                   = {}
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
  resource_group_name = dependency.resource_group.outputs.name
  location            = dependency.resource_group.outputs.location
  
  vnet_name            = dependency.naming.outputs.virtual_network
  nsg_name             = dependency.naming.outputs.network_security_group
  route_table_name     = dependency.naming.outputs.route_table
  bastion_name         = dependency.naming.outputs.bastion
  firewall_name        = dependency.naming.outputs.firewall
  firewall_policy_name = dependency.naming.outputs.firewall_policy
  nat_gateway_name     = dependency.naming.outputs.nat_gateway
  public_ip_name       = dependency.naming.outputs.public_ip
  
  vnet_address_space = ["10.0.0.0/16"]
  
  subnets = {
    "snet-gateway" = {
      address_prefixes = ["10.0.0.0/27"]
    }
    "AzureFirewallSubnet" = {
      address_prefixes = ["10.0.1.0/26"]
    }
    "AzureBastionSubnet" = {
      address_prefixes = ["10.0.2.0/26"]
    }
    "snet-management" = {
      address_prefixes  = ["10.0.3.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
    }
    "snet-shared-services" = {
      address_prefixes  = ["10.0.4.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage", "Microsoft.Sql"]
    }
    "snet-private-endpoints" = {
      address_prefixes                  = ["10.0.5.0/24"]
      private_endpoint_network_policies = "Enabled"
    }
  }
  
  enable_bastion     = local.enable_bastion
  enable_firewall    = local.enable_firewall
  enable_nat_gateway = local.enable_nat_gateway
  
  tags = local.tags
}
