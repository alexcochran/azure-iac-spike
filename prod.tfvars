#------------------------------------------------------------------------------
# Production Environment Variables
# These override common.tfvars for the production environment
#------------------------------------------------------------------------------

# Environment identification
environment = "prd"
location    = "westus2"

# Admin contact
admin_email = "platform-team@example.com"

# Production-grade settings
enable_bastion     = true   # Required for secure access
enable_firewall    = true   # Enable for production security
enable_nat_gateway = true   # Required for predictable egress

# Long retention for production compliance
log_retention_days = 365

# Production-specific storage settings
storage_replication = "GRS"  # Geo-redundant for production

# Production-specific security settings
key_vault_sku = "premium"
purge_protection = true

# Production-specific networking (different address space)
vnet_address_space = ["10.2.0.0/16"]

# Production-specific tags
tags = merge(
  {
    Environment  = "production"
    CostCenter   = "IT-Infrastructure"
    Owner        = "Platform Team"
    Application  = "Shared Services"
    ManagedBy    = "Terragrunt"
    Criticality  = "High"
    Compliance   = "Required"
  }
)