#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------

output "policy_assignment_ids" {
  description = "Map of policy assignment names to IDs"
  value = merge(
    {
      allowed_locations   = azurerm_subscription_policy_assignment.allowed_locations.id
      allowed_vm_skus     = azurerm_subscription_policy_assignment.allowed_vm_skus.id
      vm_managed_disks    = azurerm_subscription_policy_assignment.vm_managed_disks.id
      diagnostic_settings = azurerm_subscription_policy_assignment.diagnostic_settings.id
      naming_convention   = azurerm_subscription_policy_assignment.naming_convention.id
    },
    { for k, v in azurerm_subscription_policy_assignment.require_tag_rg : "require_tag_${k}" => v.id },
    var.enforce_https_storage ? { storage_https = azurerm_subscription_policy_assignment.storage_https[0].id } : {},
    var.enforce_tls_12 ? { storage_tls = azurerm_subscription_policy_assignment.storage_tls[0].id } : {},
    var.deny_public_ip ? { deny_public_ip = azurerm_subscription_policy_assignment.deny_public_ip[0].id } : {}
  )
}

output "custom_policy_definition_ids" {
  description = "IDs of custom policy definitions"
  value = {
    naming_convention = azurerm_policy_definition.naming_convention.id
  }
}
