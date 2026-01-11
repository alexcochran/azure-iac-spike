#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------

output "vnet_id" {
  description = "The ID of the hub virtual network"
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "The name of the hub virtual network"
  value       = azurerm_virtual_network.hub.name
}

output "vnet_address_space" {
  description = "The address space of the hub virtual network"
  value       = azurerm_virtual_network.hub.address_space
}

output "subnet_ids" {
  description = "Map of subnet names to their IDs"
  value       = { for k, v in azurerm_subnet.subnets : k => v.id }
}

output "management_subnet_id" {
  description = "The ID of the management subnet"
  value       = azurerm_subnet.subnets["snet-management"].id
}

output "shared_services_subnet_id" {
  description = "The ID of the shared services subnet"
  value       = azurerm_subnet.subnets["snet-shared-services"].id
}

output "private_endpoints_subnet_id" {
  description = "The ID of the private endpoints subnet"
  value       = azurerm_subnet.subnets["snet-private-endpoints"].id
}

output "bastion_id" {
  description = "The ID of the Azure Bastion host"
  value       = var.enable_bastion ? azurerm_bastion_host.hub[0].id : null
}

output "firewall_private_ip" {
  description = "The private IP address of the Azure Firewall"
  value       = var.enable_firewall ? azurerm_firewall.hub[0].ip_configuration[0].private_ip_address : null
}

output "nat_gateway_public_ip" {
  description = "The public IP address of the NAT Gateway"
  value       = var.enable_nat_gateway ? azurerm_public_ip.nat[0].ip_address : null
}

output "route_table_id" {
  description = "The ID of the route table"
  value       = azurerm_route_table.hub.id
}
