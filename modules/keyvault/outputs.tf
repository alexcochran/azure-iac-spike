#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------

output "key_vault_id" {
  description = "The ID of the Key Vault"
  value       = azurerm_key_vault.this.id
}

output "key_vault_name" {
  description = "The name of the Key Vault"
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "The URI of the Key Vault"
  value       = azurerm_key_vault.this.vault_uri
}

output "private_endpoint_ip" {
  description = "The private IP address of the Key Vault private endpoint"
  value       = var.enable_private_endpoint && var.private_endpoint_subnet_id != null ? azurerm_private_endpoint.keyvault[0].private_service_connection[0].private_ip_address : null
}
