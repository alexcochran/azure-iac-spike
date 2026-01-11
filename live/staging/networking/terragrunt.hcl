#------------------------------------------------------------------------------
# Staging Environment - Networking
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/networking.hcl"
  expose = true
}

# Staging-specific overrides - uses different address space
inputs = {
  vnet_address_space = ["10.1.0.0/16"]
  
  subnets = {
    "snet-gateway" = {
      address_prefixes = ["10.1.0.0/27"]
    }
    "AzureFirewallSubnet" = {
      address_prefixes = ["10.1.1.0/26"]
    }
    "AzureBastionSubnet" = {
      address_prefixes = ["10.1.2.0/26"]
    }
    "snet-management" = {
      address_prefixes  = ["10.1.3.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage"]
    }
    "snet-shared-services" = {
      address_prefixes  = ["10.1.4.0/24"]
      service_endpoints = ["Microsoft.KeyVault", "Microsoft.Storage", "Microsoft.Sql"]
    }
    "snet-private-endpoints" = {
      address_prefixes                  = ["10.1.5.0/24"]
      private_endpoint_network_policies = "Enabled"
    }
  }
}
