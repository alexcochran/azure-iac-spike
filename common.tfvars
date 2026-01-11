#------------------------------------------------------------------------------
# Common Variables for All Environments
# These are shared across all environments unless overridden
#------------------------------------------------------------------------------

# Organization settings
org_prefix = "corp"

# Workload identification
workload = "shared"
instance = "001"

# Common tags applied to all resources
tags = {
  CostCenter  = "IT-Infrastructure"
  Owner       = "Platform Team"
  Application = "Shared Services"
  ManagedBy   = "Terragrunt"
}

# Networking defaults
default_vnet_address_space = ["10.0.0.0/16"]

# Security defaults
default_enable_bastion     = false
default_enable_firewall    = false
default_enable_nat_gateway = true

# Monitoring defaults
default_log_retention_days = 30

# Storage defaults
default_storage_replication = "LRS"
default_enable_versioning   = true

# Key Vault defaults
default_key_vault_sku = "standard"
default_purge_protection = false