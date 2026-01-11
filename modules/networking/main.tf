#------------------------------------------------------------------------------
# Hub Virtual Network Module
# Deploys a hub network with subnets for shared services following hub-spoke topology
# Reference: https://learn.microsoft.com/en-us/azure/architecture/reference-architectures/hybrid-networking/hub-spoke
#------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

#------------------------------------------------------------------------------
# Local Variables
#------------------------------------------------------------------------------

locals {
  all_tags = merge(var.tags, {
    Module = "networking"
  })

  # Subnets that require a route table
  route_table_subnets = [
    "snet-management",
    "snet-shared-services",
    "snet-private-endpoints"
  ]

  # Subnets that require an NSG
  nsg_subnets = [
    "snet-management",
    "snet-shared-services"
  ]
}

#------------------------------------------------------------------------------
# Virtual Network
#------------------------------------------------------------------------------

resource "azurerm_virtual_network" "hub" {
  name                = var.vnet_name
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.vnet_address_space
  dns_servers         = var.dns_servers

  tags = local.all_tags
}

#------------------------------------------------------------------------------
# Subnets
#------------------------------------------------------------------------------

resource "azurerm_subnet" "subnets" {
  for_each = var.subnets

  name                                          = each.key
  resource_group_name                           = var.resource_group_name
  virtual_network_name                          = azurerm_virtual_network.hub.name
  address_prefixes                              = each.value.address_prefixes
  service_endpoints                             = each.value.service_endpoints
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = each.value.private_link_service_network_policies

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [each.value.delegation] : []
    content {
      name = delegation.value.name
      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }
}

#------------------------------------------------------------------------------
# Network Security Groups
#------------------------------------------------------------------------------

resource "azurerm_network_security_group" "management" {
  name                = "${var.nsg_name}-mgmt"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.all_tags
}

# Allow inbound RDP/SSH from Bastion subnet only
resource "azurerm_network_security_rule" "allow_bastion_inbound" {
  name                        = "AllowBastionInbound"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["22", "3389"]
  source_address_prefix       = var.subnets["AzureBastionSubnet"].address_prefixes[0]
  destination_address_prefix  = "*"
  network_security_group_name = azurerm_network_security_group.management.name
  resource_group_name         = var.resource_group_name
}

# Deny all other inbound by default
resource "azurerm_network_security_rule" "deny_all_inbound" {
  name                        = "DenyAllInbound"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  network_security_group_name = azurerm_network_security_group.management.name
  resource_group_name         = var.resource_group_name
}

resource "azurerm_network_security_group" "shared_services" {
  name                = "${var.nsg_name}-shared"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.all_tags
}

# Allow internal VNet traffic
resource "azurerm_network_security_rule" "allow_vnet_inbound" {
  name                        = "AllowVNetInbound"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "VirtualNetwork"
  network_security_group_name = azurerm_network_security_group.shared_services.name
  resource_group_name         = var.resource_group_name
}

# NSG to Subnet Associations
resource "azurerm_subnet_network_security_group_association" "management" {
  subnet_id                 = azurerm_subnet.subnets["snet-management"].id
  network_security_group_id = azurerm_network_security_group.management.id
}

resource "azurerm_subnet_network_security_group_association" "shared_services" {
  subnet_id                 = azurerm_subnet.subnets["snet-shared-services"].id
  network_security_group_id = azurerm_network_security_group.shared_services.id
}

#------------------------------------------------------------------------------
# Route Table (for centralized routing through firewall if enabled)
#------------------------------------------------------------------------------

resource "azurerm_route_table" "hub" {
  name                = var.route_table_name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.all_tags

  # Disable BGP route propagation for isolation
  bgp_route_propagation_enabled = false
}

# Default route through firewall (if enabled)
resource "azurerm_route" "default_to_firewall" {
  count = var.enable_firewall ? 1 : 0

  name                   = "default-to-firewall"
  resource_group_name    = var.resource_group_name
  route_table_name       = azurerm_route_table.hub.name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = azurerm_firewall.hub[0].ip_configuration[0].private_ip_address
}

# Default route to internet (if firewall not enabled)
resource "azurerm_route" "default_to_internet" {
  count = var.enable_firewall ? 0 : 1

  name                = "default-to-internet"
  resource_group_name = var.resource_group_name
  route_table_name    = azurerm_route_table.hub.name
  address_prefix      = "0.0.0.0/0"
  next_hop_type       = "Internet"
}

# Associate route table with subnets
resource "azurerm_subnet_route_table_association" "management" {
  subnet_id      = azurerm_subnet.subnets["snet-management"].id
  route_table_id = azurerm_route_table.hub.id
}

resource "azurerm_subnet_route_table_association" "shared_services" {
  subnet_id      = azurerm_subnet.subnets["snet-shared-services"].id
  route_table_id = azurerm_route_table.hub.id
}

#------------------------------------------------------------------------------
# NAT Gateway (for outbound connectivity)
#------------------------------------------------------------------------------

resource "azurerm_public_ip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  name                = "${var.public_ip_name}-nat"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = local.all_tags
}

resource "azurerm_nat_gateway" "hub" {
  count = var.enable_nat_gateway ? 1 : 0

  name                    = var.nat_gateway_name
  resource_group_name     = var.resource_group_name
  location                = var.location
  sku_name                = "Standard"
  idle_timeout_in_minutes = 10
  zones                   = ["1"]
  tags                    = local.all_tags
}

resource "azurerm_nat_gateway_public_ip_association" "hub" {
  count = var.enable_nat_gateway ? 1 : 0

  nat_gateway_id       = azurerm_nat_gateway.hub[0].id
  public_ip_address_id = azurerm_public_ip.nat[0].id
}

resource "azurerm_subnet_nat_gateway_association" "management" {
  count = var.enable_nat_gateway ? 1 : 0

  subnet_id      = azurerm_subnet.subnets["snet-management"].id
  nat_gateway_id = azurerm_nat_gateway.hub[0].id
}

resource "azurerm_subnet_nat_gateway_association" "shared_services" {
  count = var.enable_nat_gateway ? 1 : 0

  subnet_id      = azurerm_subnet.subnets["snet-shared-services"].id
  nat_gateway_id = azurerm_nat_gateway.hub[0].id
}

#------------------------------------------------------------------------------
# Azure Bastion (for secure VM access)
#------------------------------------------------------------------------------

resource "azurerm_public_ip" "bastion" {
  count = var.enable_bastion ? 1 : 0

  name                = "${var.public_ip_name}-bastion"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = local.all_tags
}

resource "azurerm_bastion_host" "hub" {
  count = var.enable_bastion ? 1 : 0

  name                = var.bastion_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Standard"
  tunneling_enabled   = true
  copy_paste_enabled  = true
  file_copy_enabled   = true
  tags                = local.all_tags

  ip_configuration {
    name                 = "bastion-ip-config"
    subnet_id            = azurerm_subnet.subnets["AzureBastionSubnet"].id
    public_ip_address_id = azurerm_public_ip.bastion[0].id
  }
}

#------------------------------------------------------------------------------
# Azure Firewall (optional - expensive, typically disabled for trials)
#------------------------------------------------------------------------------

resource "azurerm_public_ip" "firewall" {
  count = var.enable_firewall ? 1 : 0

  name                = "${var.public_ip_name}-afw"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
  tags                = local.all_tags
}

resource "azurerm_firewall_policy" "hub" {
  count = var.enable_firewall ? 1 : 0

  name                = var.firewall_policy_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Standard"
  tags                = local.all_tags

  dns {
    proxy_enabled = true
  }

  threat_intelligence_mode = "Alert"
}

resource "azurerm_firewall" "hub" {
  count = var.enable_firewall ? 1 : 0

  name                = var.firewall_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  firewall_policy_id  = azurerm_firewall_policy.hub[0].id
  zones               = ["1", "2", "3"]
  tags                = local.all_tags

  ip_configuration {
    name                 = "firewall-ip-config"
    subnet_id            = azurerm_subnet.subnets["AzureFirewallSubnet"].id
    public_ip_address_id = azurerm_public_ip.firewall[0].id
  }
}
