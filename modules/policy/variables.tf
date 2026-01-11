#------------------------------------------------------------------------------
# Input Variables
#------------------------------------------------------------------------------

variable "management_group_id" {
  description = "Management group ID to assign policies (optional, uses subscription if not provided)"
  type        = string
  default     = null
}

variable "subscription_id" {
  description = "Subscription ID to assign policies"
  type        = string
}

variable "allowed_locations" {
  description = "List of allowed Azure regions"
  type        = list(string)
  default     = ["eastus", "eastus2", "westus", "westus2", "centralus"]
}

variable "allowed_vm_skus" {
  description = "List of allowed VM SKUs"
  type        = list(string)
  default = [
    "Standard_B1s",
    "Standard_B1ms",
    "Standard_B2s",
    "Standard_B2ms",
    "Standard_D2s_v3",
    "Standard_D2s_v4",
    "Standard_D2s_v5"
  ]
}

variable "required_tags" {
  description = "Tags that must be present on resource groups"
  type        = list(string)
  default     = ["Environment", "Owner", "CostCenter"]
}

variable "enforce_https_storage" {
  description = "Enforce HTTPS traffic only for storage accounts"
  type        = bool
  default     = true
}

variable "enforce_tls_12" {
  description = "Enforce minimum TLS 1.2"
  type        = bool
  default     = true
}

variable "deny_public_ip" {
  description = "Deny creation of public IP addresses"
  type        = bool
  default     = false
}
