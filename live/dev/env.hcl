#------------------------------------------------------------------------------
# Development Environment Configuration
#------------------------------------------------------------------------------

locals {
  environment = "dev"
  location    = "eastus"
  org_prefix  = "corp"
  
  # Azure subscription for this environment
  # Override via environment variable: TF_VAR_subscription_id
  subscription_id = get_env("ARM_SUBSCRIPTION_ID", "")
  
  # Environment-specific settings
  workload = "shared"
  instance = "001"
  
  # Cost optimization settings for dev
  enable_bastion     = false  # ~$140/month
  enable_firewall    = false  # ~$1000/month
  enable_nat_gateway = true   # ~$45/month
  
  # Retention settings (lower for dev to reduce costs)
  log_retention_days = 30
  
  # Admin contact
  admin_email = "admin@example.com"
  
  # Common tags for all resources in this environment
  tags = {
    Environment = "dev"
    CostCenter  = "IT-Infrastructure"
    Owner       = "Platform Team"
    Application = "Shared Services"
    ManagedBy   = "Terragrunt"
  }
}
