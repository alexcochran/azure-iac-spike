#------------------------------------------------------------------------------
# Input Variables
#------------------------------------------------------------------------------

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region for resources"
  type        = string
}

variable "vnet_name" {
  description = "Name of the virtual network"
  type        = string
}

variable "nsg_name" {
  description = "Base name for network security groups"
  type        = string
}

variable "route_table_name" {
  description = "Name of the route table"
  type        = string
}

variable "bastion_name" {
  description = "Name of the bastion host"
  type        = string
}

variable "firewall_name" {
  description = "Name of the firewall"
  type        = string
}

variable "firewall_policy_name" {
  description = "Name of the firewall policy"
  type        = string
}

variable "nat_gateway_name" {
  description = "Name of the NAT gateway"
  type        = string
}

variable "public_ip_name" {
  description = "Base name for public IPs"
  type        = string
}

variable "vnet_address_space" {
  description = "Address space for the hub virtual network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnets" {
  description = "Map of subnet configurations"
  type = map(object({
    address_prefixes                      = list(string)
    service_endpoints                     = optional(list(string), [])
    private_endpoint_network_policies     = optional(string, "Disabled")
    private_link_service_network_policies = optional(bool, false)
    delegation = optional(object({
      name         = string
      service_name = string
      actions      = list(string)
    }))
  }))
  default = {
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
}

variable "enable_bastion" {
  description = "Enable Azure Bastion for secure VM access"
  type        = bool
  default     = true
}

variable "enable_firewall" {
  description = "Enable Azure Firewall for network security"
  type        = bool
  default     = false
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for outbound connectivity"
  type        = bool
  default     = true
}

variable "dns_servers" {
  description = "Custom DNS servers for the virtual network"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
