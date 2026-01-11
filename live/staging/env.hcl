#------------------------------------------------------------------------------
# Staging Environment Configuration
#------------------------------------------------------------------------------

locals {
  environment = "stg"
  location    = "eastus"
  org_prefix  = "corp"
  
  # Azure subscription for this environment
  # Can be same as dev or separate subscription for isolation
  subscription_id = get_env("ARM_SUBSCRIPTION_ID", "")
  
  # Environment-specific settings
  workload = "shared"
  instance = "001"
  
  # Staging mirrors production more closely
  enable_bastion     = true   # Enable for staging testing
  enable_firewall    = false  # Still disabled for cost
  enable_nat_gateway = true
  
  # Retention settings (moderate for staging)
  log_retention_days = 60
  
  # Admin contact
  admin_email = "admin@example.com"
  
  # Common tags for all resources in this environment
  tags = {
    Environment = "staging"
    CostCenter  = "IT-Infrastructure"
    Owner       = "Platform Team"
    Application = "Shared Services"
    ManagedBy   = "Terragrunt"
  }
}
