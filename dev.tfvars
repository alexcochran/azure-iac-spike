#------------------------------------------------------------------------------
# Development Environment Variables
# These override common.tfvars for the dev environment
#------------------------------------------------------------------------------

# Environment identification
environment = "dev"
location    = "westus2"

# Admin contact
admin_email = "admin@example.com"

# Cost optimization for dev
enable_bastion     = false  # ~$140/month
enable_firewall    = false  # ~$1000/month
enable_nat_gateway = true   # ~$45/month

# Reduced retention for dev
log_retention_days = 30

# Dev-specific storage settings
storage_replication = "LRS"

# Dev-specific security settings
key_vault_sku = "standard"
purge_protection = false

# Dev-specific networking
vnet_address_space = ["10.0.0.0/16"]

# Dev-specific tags
tags = merge(
  {
    Environment = "dev"
    CostCenter  = "IT-Infrastructure"
    Owner       = "Platform Team"
    Application = "Shared Services"
    ManagedBy   = "Terragrunt"
  }
)