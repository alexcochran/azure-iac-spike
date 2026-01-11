#------------------------------------------------------------------------------
# Root Terragrunt Configuration
# This file contains the common configuration for all environments
#------------------------------------------------------------------------------

locals {
  # Parse the file path to extract environment and component information
  parsed = regex(".*/live/(?P<env>[^/]+)/(?P<component>[^/]+)", get_terragrunt_dir())
  
  # Load environment-specific variables
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  
  # Load region-specific variables (optional, if exists)
  region_vars = try(read_terragrunt_config(find_in_parent_folders("region.hcl")), { locals = {} })
  
  # Common variables
  environment = local.env_vars.locals.environment
  location    = local.env_vars.locals.location
  org_prefix  = local.env_vars.locals.org_prefix
  
  # Azure configuration
  subscription_id = local.env_vars.locals.subscription_id
  tenant_id       = get_env("ARM_TENANT_ID", "")
  
  # State configuration
  state_resource_group  = "rg-terraform-state-${local.org_prefix}"
  state_storage_account = "st${local.org_prefix}tfstate"
  state_container       = "tfstate"
}

#------------------------------------------------------------------------------
# Remote State Configuration (Azure Storage)
#------------------------------------------------------------------------------

remote_state {
  backend = "azurerm"
  
  config = {
    resource_group_name  = local.state_resource_group
    storage_account_name = local.state_storage_account
    container_name       = local.state_container
    key                  = "${local.environment}/${path_relative_to_include()}/terraform.tfstate"
    
    # Use Azure AD authentication (OIDC compatible)
    use_azuread_auth = true
  }
  
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

#------------------------------------------------------------------------------
# Provider Generation
#------------------------------------------------------------------------------

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    terraform {
      required_version = ">= 1.5.0"
      
      required_providers {
        azurerm = {
          source  = "hashicorp/azurerm"
          version = "~> 3.80"
        }
        azuread = {
          source  = "hashicorp/azuread"
          version = "~> 2.45"
        }
      }
    }

    provider "azurerm" {
      features {
        key_vault {
          purge_soft_delete_on_destroy    = false
          recover_soft_deleted_key_vaults = true
        }
        resource_group {
          prevent_deletion_if_contains_resources = false
        }
      }
      
      subscription_id = "${local.subscription_id}"
    }

    provider "azuread" {}
  EOF
}

#------------------------------------------------------------------------------
# Common Inputs for All Modules
#------------------------------------------------------------------------------

inputs = {
  environment     = local.environment
  location        = local.location
  org_prefix      = local.org_prefix
  subscription_id = local.subscription_id
  tenant_id       = local.tenant_id
}

#------------------------------------------------------------------------------
# Terragrunt Settings
#------------------------------------------------------------------------------

# Retry configuration for transient errors
retry_max_attempts       = 3
retry_sleep_interval_sec = 5

# Skip certain Terragrunt prompts in CI
terraform {
  # Extra arguments for all terraform commands
  extra_arguments "common_vars" {
    commands = get_terraform_commands_that_need_vars()
    
    optional_var_files = [
      find_in_parent_folders("common.tfvars", "skip-if-not-exist"),
      find_in_parent_folders("${local.environment}.tfvars", "skip-if-not-exist"),
    ]
  }
  
  # Parallelism for faster applies
  extra_arguments "parallelism" {
    commands  = ["apply", "plan", "destroy"]
    arguments = ["-parallelism=20"]
  }
}
