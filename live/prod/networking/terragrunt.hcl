#------------------------------------------------------------------------------
# Production Environment - Networking
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/networking.hcl"
  expose = true
}

# Production-specific overrides - uses different address space
inputs = {
  vnet_address_space = ["10.2.0.0/16"]
  
  subnets = {
    "snet-gateway" = {
      address_prefixes = ["10.2.0.0/27"]
    }
    "AzureFirewallSubnet" = {
      address_prefixes = ["10.2.1.0/26"]
    }
    "AzureBastionSubnet" = {
      address_prefixes = ["10.2.2.0/26"]
    }
    "snet-management" = {
      address_prefixes  = ["10.2.3.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
    }
    "snet-shared-services" = {
      address_prefixes  = ["10.2.4.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage", "Microsoft.Sql"]
    }
    "snet-private-endpoints" = {
      address_prefixes                  = ["10.2.5.0/24"]
      private_endpoint_network_policies = "Enabled"
    }
  }
  
  # Production enables all security features
  enable_bastion     = true
  enable_firewall    = true
  enable_nat_gateway = true
}
