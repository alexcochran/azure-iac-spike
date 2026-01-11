#------------------------------------------------------------------------------
# Production Environment Configuration
#------------------------------------------------------------------------------

locals {
  environment = "prd"
  location    = "eastus"
  org_prefix  = "corp"
  
  # Azure subscription for this environment
  # Strongly recommended to use a separate subscription for production
  subscription_id = get_env("ARM_SUBSCRIPTION_ID", "")
  
  # Environment-specific settings
  workload = "shared"
  instance = "001"
  
  # Production-grade settings
  enable_bastion     = true   # Required for secure access
  enable_firewall    = true   # Enable for production security
  enable_nat_gateway = true   # Required for predictable egress
  
  # Retention settings (longer for production compliance)
  log_retention_days = 365
  
  # Admin contact
  admin_email = "platform-team@example.com"
  
  # Common tags for all resources in this environment
  tags = {
    Environment  = "production"
    CostCenter   = "IT-Infrastructure"
    Owner        = "Platform Team"
    Application  = "Shared Services"
    ManagedBy    = "Terragrunt"
    Criticality  = "High"
    Compliance   = "Required"
  }
}
