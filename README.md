# Azure Infrastructure Monorepo with Terragrunt

This repository contains a Terragrunt-based monorepo for deploying Azure shared infrastructure across multiple environments. It follows Microsoft Cloud Adoption Framework (CAF) best practices and implements a hub-spoke network topology.

## 🏗️ Architecture Overview

```
azure-paas-spike/
├── terragrunt.hcl              # Root configuration with remote state
├── common.tfvars               # Shared variables across all environments
├── dev.tfvars                  # Dev environment overrides
├── staging.tfvars              # Staging environment overrides
├── prod.tfvars                 # Production environment overrides
├── modules/                    # Reusable Terraform modules
│   ├── naming/                 # CAF-compliant resource naming
│   ├── resource-group/         # Resource group creation
│   ├── networking/             # Hub VNet, subnets, NSGs, Bastion, Firewall
│   ├── keyvault/               # Azure Key Vault with RBAC and private endpoints
│   ├── storage/                # Storage account with security best practices
│   ├── log-analytics/          # Centralized logging and monitoring
│   └── policy/                 # Azure Policy governance
├── live/                       # Terragrunt environment configurations
│   ├── _envcommon/             # Shared environment configurations
│   ├── dev/                    # Development environment
│   ├── staging/                # Staging environment
│   └── prod/                   # Production environment
├── scripts/                    # Utility scripts
│   └── bootstrap-terragrunt.sh # Azure bootstrap script
└── .github/workflows/         # CI/CD pipelines
    └── terragrunt.yml          # GitHub Actions workflow
```

## 🚀 Quick Start

### Prerequisites

- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli) installed
- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- [Terragrunt](https://terragrunt.gruntwork.io/docs/getting-started/install/) >= 0.54.0
- Azure subscription with appropriate permissions

### 1. Bootstrap Azure Resources

Run the bootstrap script to create the necessary Azure resources for state management:

```bash
./scripts/bootstrap-terragrunt.sh \
    --location eastus \
    --prefix corp \
    --github-org your-org \
    --github-repo azure-infra-monorepo
```

### 2. Configure Environment Variables

Copy and customize the tfvars files for your organization:

```bash
# Edit common settings
cp common.tfvars.example common.tfvars

# Edit environment-specific settings
cp dev.tfvars.example dev.tfvars
cp staging.tfvars.example staging.tfvars
cp prod.tfvars.example prod.tfvars
```

### 3. Deploy Infrastructure

#### Development Environment

```bash
cd live/dev

# Initialize all components
terragrunt run-all init

# Plan all changes
terragrunt run-all plan

# Apply all changes
terragrunt run-all apply
```

#### Deploy Specific Components

```bash
# Deploy only networking
terragrunt run-all apply --terragrunt-include-dir networking

# Deploy only key vault
terragrunt run-all apply --terragrunt-include-dir keyvault
```

#### Other Environments

```bash
# Staging
cd live/staging && terragrunt run-all plan

# Production
cd live/prod && terragrunt run-all plan
```

## 🌍 Multi-Environment Support

This monorepo supports multiple environments with isolated infrastructure:

### Environment Isolation

- **Dev**: `10.0.0.0/16` address space, cost-optimized settings
- **Staging**: `10.1.0.0/16` address space, production-like settings
- **Prod**: `10.2.0.0/16` address space, full security and compliance

### Environment-Specific Configuration

Each environment can override common settings through:

1. **Environment files**: `live/{env}/env.hcl`
2. **TFVars files**: `{env}.tfvars`
3. **Component overrides**: `live/{env}/{component}/terragrunt.hcl`

### Example: Dev vs Prod Settings

| Setting | Dev | Prod |
|---------|-----|------|
| Address Space | `10.0.0.0/16` | `10.2.0.0/16` |
| Bastion | Disabled | Enabled |
| Firewall | Disabled | Enabled |
| Key Vault SKU | Standard | Premium |
| Log Retention | 30 days | 365 days |
| Storage Replication | LRS | GRS |

## 📦 Modules

### Naming Module (`modules/naming`)

Implements Microsoft Cloud Adoption Framework (CAF) naming conventions:

```hcl
# Example outputs
resource_group     = "rg-shared-dev-eus-001"
virtual_network    = "vnet-shared-dev-eus-001"
key_vault          = "kv-shared-dev-eus-001"
storage_account    = "stcorpshareddeveus001"
```

### Networking Module (`modules/networking`)

Deploys hub network with:
- Virtual Network with configurable address space
- Subnets for Gateway, Firewall, Bastion, Management, Shared Services, Private Endpoints
- Network Security Groups with security rules
- Route Tables for centralized routing
- Optional NAT Gateway, Bastion Host, Azure Firewall

### Key Vault Module (`modules/keyvault`)

Deploys secure Key Vault with:
- RBAC authorization (recommended)
- Private endpoints for network isolation
- Diagnostic logging to Log Analytics
- Role-based access control
- Purge protection and soft delete

### Storage Module (`modules/storage`)

Deploys secure storage account with:
- Private endpoints for all storage services
- Diagnostic logging
- Configurable replication (LRS/ZRS/GRS)
- Blob containers and file shares
- Versioning and retention policies

### Log Analytics Module (`modules/log-analytics`)

Deploys centralized logging with:
- Log Analytics workspace
- Automation account for Update Management
- Data Collection Rules for monitoring
- Azure Monitor solutions
- Role-based access control

### Policy Module (`modules/policy`)

Deploys governance policies:
- Allowed locations
- VM size restrictions
- Required tags
- HTTPS enforcement
- Naming convention compliance

## 🔧 Configuration

### Common Variables (`common.tfvars`)

```hcl
# Organization settings
org_prefix = "corp"
workload   = "shared"
instance   = "001"

# Common tags
tags = {
  CostCenter  = "IT-Infrastructure"
  Owner       = "Platform Team"
  Application = "Shared Services"
  ManagedBy   = "Terragrunt"
}
```

### Environment Variables (`dev.tfvars`)

```hcl
# Environment identification
environment = "dev"
location    = "eastus"

# Cost optimization
enable_bastion  = false
enable_firewall = false

# Reduced retention
log_retention_days = 30
```

### Component Configuration (`live/dev/networking/terragrunt.hcl`)

```hcl
include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/networking.hcl"
  expose = true
}

# Dev-specific overrides
inputs = {
  vnet_address_space = ["10.0.0.0/16"]
  enable_bastion     = false
}
```

## 🔄 CI/CD Pipeline

The repository includes a GitHub Actions workflow that:

1. **Validates** all Terraform modules and Terragrunt configurations
2. **Plans** changes for each environment on PRs
3. **Applies** changes automatically on main branch merge
4. **Supports** manual deployments with environment and component selection

### Workflow Triggers

- **Pull Request**: Validates and plans changes
- **Push to main**: Applies changes to dev environment
- **Manual Dispatch**: Deploy specific environments/components

### Required GitHub Secrets

```
AZURE_CLIENT_ID:       <Azure AD App ID>
AZURE_TENANT_ID:       <Azure AD Tenant ID>
```

### Required GitHub Variables

```
AZURE_SUBSCRIPTION_ID_DEV:     <Dev Subscription ID>
AZURE_SUBSCRIPTION_ID_STAGING: <Staging Subscription ID>
AZURE_SUBSCRIPTION_ID_PROD:    <Prod Subscription ID>
```

## 🏢 Enterprise Features

### State Management

- Remote state in Azure Storage with versioning
- Environment isolation through state key separation
- Automatic state locking and encryption

### Security

- Azure AD OIDC authentication (no stored credentials)
- Private endpoints for all services
- Network isolation with NSGs and firewalls
- RBAC authorization throughout

### Governance

- Azure Policy enforcement
- CAF naming conventions
- Required tags and compliance
- Diagnostic logging for all resources

### Cost Optimization

- Environment-specific resource sizing
- Feature toggles for expensive services
- Appropriate replication strategies
- Automated budget alerts

## 🛠️ Advanced Usage

### Cross-Environment Dependencies

Terragrunt automatically handles dependencies between components:

```hcl
dependency "networking" {
  config_path = "../networking"
}

inputs = {
  private_endpoint_subnet_id = dependency.networking.outputs.private_endpoints_subnet_id
}
```

### Custom Modules

Add custom modules to the `modules/` directory and reference them:

```hcl
terraform {
  source = "${get_repo_root()}/modules/custom-module"
}
```

### Environment Promotion

Promote configurations between environments:

```bash
# Copy dev config to staging
cp -r live/dev/* live/staging/

# Update environment-specific settings
vim live/staging/env.hcl
```

### Multi-Region Deployment

Add region-specific configurations:

```bash
# Create region directory
mkdir -p live/dev/us-east live/dev/us-west

# Add region-specific overrides
echo 'location = "eastus"' > live/dev/us-east/region.hcl
```

## 🔍 Troubleshooting

### Common Issues

1. **State Lock Issues**
   ```bash
   terragrunt force-unlock <lock-id>
   ```

2. **Dependency Resolution**
   ```bash
   terragrunt graph-dependencies | dot -Tpng > deps.png
   ```

3. **Debug Mode**
   ```bash
   TERRAGRUNT_DEBUG=true terragrunt plan
   ```

### Validation Commands

```bash
# Validate all configurations
terragrunt run-all validate

# Check formatting
terragrunt run-all fmt --check

# Show dependency graph
terragrunt run-all graph
```

## 📚 Best Practices

### Repository Structure

- Keep modules small and focused
- Use consistent naming conventions
- Document all variables and outputs
- Include examples in module READMEs

### Terragrunt Usage

- Use `include` for shared configurations
- Leverage `dependency` blocks for component coupling
- Implement proper error handling
- Use mock outputs for validation

### Azure Resources

- Follow CAF naming conventions
- Implement least-privilege access
- Enable diagnostic logging everywhere
- Use private endpoints when possible

### Cost Management

- Monitor resource usage regularly
- Use appropriate VM sizes and storage tiers
- Implement budget alerts
- Clean up unused resources

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For questions and support:

- Create an issue in this repository
- Check the [Terragrunt documentation](https://terragrunt.gruntwork.io/)
- Review the [Azure documentation](https://docs.microsoft.com/en-us/azure/)

---

**Note**: This repository is designed to be a foundation for Azure infrastructure. Customize it to fit your organization's specific requirements and compliance needs.