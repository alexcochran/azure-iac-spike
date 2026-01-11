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

variable "workspace_name" {
  description = "Name of the Log Analytics workspace"
  type        = string
}

variable "automation_account_name" {
  description = "Name of the automation account"
  type        = string
}

variable "sku" {
  description = "SKU for the Log Analytics workspace"
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["Free", "Standalone", "PerNode", "PerGB2018", "Premium", "Standard"], var.sku)
    error_message = "Invalid SKU specified."
  }
}

variable "retention_in_days" {
  description = "Data retention period in days"
  type        = number
  default     = 30

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "Retention must be between 30 and 730 days."
  }
}

variable "daily_quota_gb" {
  description = "Daily ingestion quota in GB (-1 for unlimited)"
  type        = number
  default     = -1
}

variable "enable_solutions" {
  description = "List of solutions to enable"
  type        = list(string)
  default = [
    "SecurityCenterFree",
    "AzureActivity",
    "ChangeTracking",
    "Updates",
    "VMInsights"
  ]
}

variable "enable_automation_account" {
  description = "Enable linked automation account"
  type        = bool
  default     = true
}

variable "reader_object_ids" {
  description = "List of Azure AD object IDs to grant Log Analytics Reader role"
  type        = list(string)
  default     = []
}

variable "contributor_object_ids" {
  description = "List of Azure AD object IDs to grant Log Analytics Contributor role"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
