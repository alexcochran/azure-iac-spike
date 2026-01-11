#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------

output "workspace_id" {
  description = "The ID of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.this.id
}

output "workspace_name" {
  description = "The name of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.this.name
}

output "workspace_customer_id" {
  description = "The workspace (customer) ID"
  value       = azurerm_log_analytics_workspace.this.workspace_id
}

output "primary_shared_key" {
  description = "The primary shared key for the workspace"
  value       = azurerm_log_analytics_workspace.this.primary_shared_key
  sensitive   = true
}

output "secondary_shared_key" {
  description = "The secondary shared key for the workspace"
  value       = azurerm_log_analytics_workspace.this.secondary_shared_key
  sensitive   = true
}

output "automation_account_id" {
  description = "The ID of the automation account"
  value       = var.enable_automation_account ? azurerm_automation_account.this[0].id : null
}

output "automation_account_name" {
  description = "The name of the automation account"
  value       = var.enable_automation_account ? azurerm_automation_account.this[0].name : null
}

output "automation_account_identity" {
  description = "The managed identity of the automation account"
  value       = var.enable_automation_account ? azurerm_automation_account.this[0].identity[0].principal_id : null
}

output "dcr_vm_insights_id" {
  description = "The ID of the VM Insights data collection rule"
  value       = azurerm_monitor_data_collection_rule.vm_insights.id
}

output "dcr_security_id" {
  description = "The ID of the security data collection rule"
  value       = azurerm_monitor_data_collection_rule.security.id
}
