# Consuming Shared Infrastructure

This guide shows how other projects can consume the shared infrastructure deployed by this monorepo.

## 🏗️ Architecture Overview

Projects consume shared infrastructure through:
1. **Hub-Spoke Networking**: Spoke VNet peering to hub network
2. **Shared Services**: Access to Key Vault, Storage, Log Analytics
3. **Identity**: Azure AD integration and role assignments
4. **DNS**: Private DNS zones for service discovery

## 📦 Project Setup

### 1. Create Project Repository

```
my-app-infrastructure/
├── terragrunt.hcl
├── dev.tfvars
├── live/
│   ├── dev/
│   │   └── app/
│   └── prod/
│       └── app/
└── modules/
    └── app/
```

### 2. Reference Shared Infrastructure

```hcl
# my-app-infrastructure/live/dev/app/terragrunt.hcl

terraform {
  source = "git::ssh://git@github.com:your-org/azure-infra-monorepo.git//modules/networking?ref=v1.0.0"
}

include "root" {
  path = find_in_parent_folders()
}

# Remote state configuration
remote_state {
  backend = "azurerm"
  config = {
    resource_group_name  = "rg-terraform-state-corp"
    storage_account_name = "stcorptfstate"
    container_name       = "tfstate"
    key                  = "my-app/dev/app/terraform.tfstate"
  }
}

locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
}

inputs = {
  # Reference existing shared network
  vnet_address_space = ["10.10.0.0/16"]
  hub_vnet_id       = "/subscriptions/.../resourceGroups/rg-shared-prd-eus-001/providers/Microsoft.Network/virtualNetworks/vnet-shared-prd-eus-001"
  
  # Create spoke network
  enable_vnet_peering = true
}
```

### 3. Access Shared Services

```hcl
# my-app-infrastructure/live/dev/app/terragrunt.hcl

dependency "shared_keyvault" {
  config_path = "../../../../azure-infra-monorepo/live/dev/keyvault"
}

dependency "shared_storage" {
  config_path = "../../../../azure-infra-monorepo/live/dev/storage"
}

dependency "shared_loganalytics" {
  config_path = "../../../../azure-infra-monorepo/live/dev/log-analytics"
}

inputs = {
  # Use shared Key Vault for secrets
  key_vault_id = dependency.shared_keyvault.outputs.key_vault_id
  
  # Use shared storage for artifacts
  storage_account_name = dependency.shared_storage.outputs.storage_account_name
  
  # Send logs to shared Log Analytics
  log_analytics_workspace_id = dependency.shared_loganalytics.outputs.workspace_id
}
```

## 🔧 Project Examples

### Web Application Infrastructure

```hcl
# live/dev/app/main.tf

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = var.resource_group_name
  virtual_network_name = var.vnet_name
  address_prefixes     = ["10.10.1.0/24"]
  
  delegation {
    name = "app-delegation"
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

# VNet Peering to Hub
resource "azurerm_virtual_network_peering" "to_hub" {
  name                      = "peer-app-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = var.vnet_name
  remote_virtual_network_id = var.hub_vnet_id
  
  allow_virtual_network_access = true
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
}

# App Service Plan
resource "azurerm_service_plan" "app" {
  name                = var.app_service_plan_name
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "B1"
}

# App Service
resource "azurerm_linux_web_app" "app" {
  name                = var.app_name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.app.id
  
  site_config {
    linux_fx_version = "PYTHON|3.9"
  }
  
  # Use shared Key Vault for app settings
  app_settings = {
    "APPINSIGHTS_CONNECTIONSTRING" = "@Microsoft.KeyVault(SecretUri=${var.key_vault_id}/secrets/app-insights-connection-string)"
    "DATABASE_CONNECTION_STRING" = "@Microsoft.KeyVault(SecretUri=${var.key_vault_id}/secrets/database-connection-string)"
  }
  
  # Send logs to shared Log Analytics
  logs {
    application_logs {
      file_system_level = "Verbose"
    }
    
    http_logs {
      file_system_level = "Verbose"
    }
    
    detailed_error_messages = true
    failed_request_tracing    = true
  }
}

# Private DNS for service discovery
resource "azurerm_private_dns_zone" "app" {
  name                = "app.local"
  resource_group_name = var.resource_group_name
}

resource "azurerm_private_dns_a_record" "app" {
  name                = var.app_name
  zone_name           = azurerm_private_dns_zone.app.name
  resource_group_name = var.resource_group_name
  ttl                 = 300
  records             = [azurerm_linux_web_app.app.default_hostname]
}
```

### Database Infrastructure

```hcl
# live/dev/database/main.tf

resource "azurerm_subnet" "database" {
  name                 = "snet-database"
  resource_group_name  = var.resource_group_name
  virtual_network_name = var.vnet_name
  address_prefixes     = ["10.10.2.0/24"]
  
  service_endpoints = ["Microsoft.Sql"]
}

# Private Endpoint to Key Vault for managed identity
resource "azurerm_private_endpoint" "keyvault" {
  name                = "pe-kvault-database"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = azurerm_subnet.database.id
  
  private_service_connection {
    name                           = "psc-keyvault"
    private_connection_resource_id = var.key_vault_id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }
}

# Azure SQL Database with managed identity
resource "azurerm_mssql_server" "database" {
  name                         = var.database_server_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login           = "sqladmin"
  
  # Use managed identity
  azuread_administrator {
    login_username = "CloudSQLAdmin"
    object_id     = data.azurerm_client_config.current.object_id
  }
  
  # Minimum TLS version
  minimum_tls_version = "1.2"
}

resource "azurerm_mssql_database" "app" {
  name           = var.database_name
  server_id     = azurerm_mssql_server.database.id
  collation     = "SQL_Latin1_General_CP1_CI_AS"
  
  # Auto-pause for cost savings
  auto_pause_delay_in_minutes = 60
}
```

## 🔗 Integration Patterns

### 1. Hub-Spoke Networking

```hcl
# Spoke VNet configuration
resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                      = "peer-${local.suffix}-to-hub"
  resource_group_name       = local.resource_group_name
  virtual_network_name      = local.vnet_name
  remote_virtual_network_id = data.terraform_remote_state.shared.outputs.vnet_id
  
  allow_virtual_network_access = true
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
}
```

### 2. Shared Key Vault Access

```hcl
# Grant project managed identity access to shared Key Vault
resource "azurerm_role_assignment" "keyvault_secrets_user" {
  scope                = var.shared_key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.project.principal_id
}

# Store project secrets in shared Key Vault
resource "azurerm_key_vault_secret" "app_settings" {
  name         = "app-settings"
  value        = jsonencode(local.app_settings)
  key_vault_id = var.shared_key_vault_id
  content_type = "application/json"
}
```

### 3. Centralized Logging

```hcl
# Send all logs to shared Log Analytics
resource "azurerm_monitor_diagnostic_setting" "app_service" {
  name                       = "diag-${local.app_name}"
  target_resource_id         = azurerm_linux_web_app.app.id
  log_analytics_workspace_id = var.shared_log_analytics_workspace_id
  
  enabled_log {
    category = "AppServiceHTTPLogs"
  }
  
  enabled_log {
    category = "AppServiceConsoleLogs"
  }
  
  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
```

## 🚀 Deployment Process

### 1. Project Bootstrap

```bash
# Clone shared infrastructure repo
git clone git@github.com:your-org/azure-infra-monorepo.git

# Deploy shared infrastructure
cd azure-infra-monorepo/live/dev
terragrunt run-all apply

# Get outputs for project configuration
terragrunt run-all output
```

### 2. Project Deployment

```bash
# Clone project repo
git clone git@github.com:your-org/my-app-infrastructure.git

cd my-app-infrastructure/live/dev

# Initialize with shared infrastructure state
terragrunt run-all init

# Deploy project infrastructure
terragrunt run-all apply
```

### 3. Environment Promotion

```bash
# Promote from dev to staging
cd my-app-infrastructure

# Copy dev configuration to staging
cp -r live/dev/* live/staging/

# Update environment-specific variables
vim live/staging/env.hcl

# Deploy to staging
cd live/staging && terragrunt run-all apply
```

## 📋 Best Practices

### 1. State Management

- Use separate state files per project and environment
- Implement state locking in team environments
- Regular state backup and versioning

### 2. Network Design

- Follow hub-spoke topology
- Use separate address spaces per project
- Implement proper subnet delegation
- Enable service endpoints as needed

### 3. Security

- Use managed identities over service principals
- Implement least-privilege access
- Enable private endpoints where possible
- Follow Azure security best practices

### 4. Governance

- Apply resource tagging consistently
- Use Azure Policy for compliance
- Implement budget alerts
- Regular cost monitoring

### 5. Operations

- Centralized logging and monitoring
- Automated backup and disaster recovery
- Regular security assessments
- Performance monitoring and alerting

## 🔧 Troubleshooting

### Common Issues

1. **VNet Peering Failures**
   - Check address space overlaps
   - Verify subscription permissions
   - Validate peer dependencies

2. **Private Endpoint Connectivity**
   - Ensure subnet has private endpoint network policies enabled
   - Check DNS zone configuration
   - Verify service integration

3. **Identity and Access Issues**
   - Confirm managed identity has required permissions
   - Check Azure AD role assignments
   - Validate Key Vault access policies

4. **State Management Issues**
   - Check backend configuration
   - Verify storage account access
   - Clear Terragrunt cache if needed

### Debug Commands

```bash
# Check Terragrunt configuration
terragrunt validate

# Show dependency graph
terragrunt graph-dependencies

# Dry run without making changes
terragrunt run-all plan

# Debug with verbose output
TERRAGRUNT_DEBUG=true terragrunt run-all apply
```

## 📚 Additional Resources

- [Terragrunt Documentation](https://terragrunt.gruntwork.io/)
- [Azure Networking Best Practices](https://docs.microsoft.com/en-us/azure/architecture/framework/security/network-security)
- [Azure Identity Best Practices](https://docs.microsoft.com/en-us/azure/security/fundamentals/identity-best-practices)
- [Azure Governance Best Practices](https://docs.microsoft.com/en-us/azure/governance/policy/)