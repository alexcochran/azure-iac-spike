#!/bin/bash
#------------------------------------------------------------------------------
# Azure Infrastructure Bootstrap Script for Terragrunt
# Creates the initial resources needed for Terragrunt state management
# and configures Azure AD for GitHub Actions OIDC authentication
#------------------------------------------------------------------------------

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
LOCATION="${LOCATION:-eastus}"
ORG_PREFIX="${ORG_PREFIX:-corp}"
GITHUB_ORG="${GITHUB_ORG:-}"
GITHUB_REPO="${GITHUB_REPO:-}"

#------------------------------------------------------------------------------
# Functions
#------------------------------------------------------------------------------

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Bootstrap Azure infrastructure for Terragrunt.

Options:
    -l, --location      Azure region (default: eastus)
    -p, --prefix        Organization prefix 3-5 chars (default: corp)
    -g, --github-org    GitHub organization/user name
    -r, --github-repo   GitHub repository name
    -h, --help          Show this help message

Example:
    $0 --location eastus --prefix acme --github-org myorg --github-repo azure-infra

EOF
    exit 1
}

#------------------------------------------------------------------------------
# Parse Arguments
#------------------------------------------------------------------------------

while [[ $# -gt 0 ]]; do
    case $1 in
        -l|--location)
            LOCATION="$2"
            shift 2
            ;;
        -p|--prefix)
            ORG_PREFIX="$2"
            shift 2
            ;;
        -g|--github-org)
            GITHUB_ORG="$2"
            shift 2
            ;;
        -r|--github-repo)
            GITHUB_REPO="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            ;;
    esac
done

#------------------------------------------------------------------------------
# Validate Prerequisites
#------------------------------------------------------------------------------

log_info "Checking prerequisites..."

if ! command -v az &> /dev/null; then
    log_error "Azure CLI is not installed. Please install it first."
    exit 1
fi

if ! az account show &> /dev/null; then
    log_error "Not logged in to Azure. Please run 'az login' first."
    exit 1
fi

#------------------------------------------------------------------------------
# Get Current Context
#------------------------------------------------------------------------------

SUBSCRIPTION_ID=$(az account show --query id -o tsv)
SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
TENANT_ID=$(az account show --query tenantId -o tsv)

log_info "Using subscription: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"

#------------------------------------------------------------------------------
# Create Resource Group for Terragrunt State
#------------------------------------------------------------------------------

STATE_RG_NAME="rg-terraform-state-${ORG_PREFIX}"
STATE_STORAGE_NAME="st${ORG_PREFIX}tfstate$(echo $SUBSCRIPTION_ID | cut -c1-8)"
STATE_CONTAINER_NAME="tfstate"

log_info "Creating resource group for Terragrunt state: $STATE_RG_NAME"
az group create \
    --name "$STATE_RG_NAME" \
    --location "$LOCATION" \
    --tags "Purpose=TerragruntState" "ManagedBy=Bootstrap" \
    --output none

#------------------------------------------------------------------------------
# Create Storage Account for Terragrunt State
#------------------------------------------------------------------------------

log_info "Creating storage account for Terragrunt state: $STATE_STORAGE_NAME"
az storage account create \
    --name "$STATE_STORAGE_NAME" \
    --resource-group "$STATE_RG_NAME" \
    --location "$LOCATION" \
    --sku Standard_GRS \
    --kind StorageV2 \
    --https-only true \
    --min-tls-version TLS1_2 \
    --allow-blob-public-access false \
    --tags "Purpose=TerragruntState" "ManagedBy=Bootstrap" \
    --output none

# Enable versioning for state recovery
log_info "Enabling blob versioning..."
az storage account blob-service-properties update \
    --account-name "$STATE_STORAGE_NAME" \
    --resource-group "$STATE_RG_NAME" \
    --enable-versioning true \
    --output none

# Create container
log_info "Creating blob container: $STATE_CONTAINER_NAME"
az storage container create \
    --name "$STATE_CONTAINER_NAME" \
    --account-name "$STATE_STORAGE_NAME" \
    --auth-mode login \
    --output none

#------------------------------------------------------------------------------
# Create Azure AD Application for GitHub Actions (OIDC)
#------------------------------------------------------------------------------

if [[ -n "$GITHUB_ORG" && -n "$GITHUB_REPO" ]]; then
    APP_NAME="sp-github-${GITHUB_REPO}-terragrunt"
    
    log_info "Creating Azure AD application: $APP_NAME"
    
    # Create the app registration
    APP_ID=$(az ad app create \
        --display-name "$APP_NAME" \
        --query appId -o tsv)
    
    # Create service principal
    log_info "Creating service principal..."
    SP_ID=$(az ad sp create \
        --id "$APP_ID" \
        --query id -o tsv)
    
    # Add federated credentials for GitHub Actions
    log_info "Adding federated credentials for GitHub Actions OIDC..."
    
    # Main branch
    az ad app federated-credential create \
        --id "$APP_ID" \
        --parameters "{
            \"name\": \"github-actions-main\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:ref:refs/heads/main\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" \
        --output none
    
    # Pull requests
    az ad app federated-credential create \
        --id "$APP_ID" \
        --parameters "{
            \"name\": \"github-actions-pr\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:pull_request\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" \
        --output none
    
    # Environment: dev
    az ad app federated-credential create \
        --id "$APP_ID" \
        --parameters "{
            \"name\": \"github-actions-dev\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:environment:dev\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" \
        --output none
    
    # Environment: staging
    az ad app federated-credential create \
        --id "$APP_ID" \
        --parameters "{
            \"name\": \"github-actions-staging\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:environment:staging\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" \
        --output none
    
    # Environment: prod
    az ad app federated-credential create \
        --id "$APP_ID" \
        --parameters "{
            \"name\": \"github-actions-prod\",
            \"issuer\": \"https://token.actions.githubusercontent.com\",
            \"subject\": \"repo:${GITHUB_ORG}/${GITHUB_REPO}:environment:prod\",
            \"audiences\": [\"api://AzureADTokenExchange\"]
        }" \
        --output none
    
    # Assign Contributor role at subscription level
    log_info "Assigning Contributor role to service principal..."
    az role assignment create \
        --assignee "$APP_ID" \
        --role "Contributor" \
        --scope "/subscriptions/$SUBSCRIPTION_ID" \
        --output none
    
    # Assign User Access Administrator for RBAC management
    log_info "Assigning User Access Administrator role..."
    az role assignment create \
        --assignee "$APP_ID" \
        --role "User Access Administrator" \
        --scope "/subscriptions/$SUBSCRIPTION_ID" \
        --output none
fi

#------------------------------------------------------------------------------
# Create Resource Lock on State Storage
#------------------------------------------------------------------------------

log_info "Creating delete lock on state storage..."
az lock create \
    --name "terragrunt-state-lock" \
    --resource-group "$STATE_RG_NAME" \
    --lock-type CanNotDelete \
    --notes "Prevents accidental deletion of Terragrunt state" \
    --output none

#------------------------------------------------------------------------------
# Output Configuration
#------------------------------------------------------------------------------

echo ""
echo "============================================================"
echo "Terragrunt Bootstrap Complete!"
echo "============================================================"
echo ""
echo "Terragrunt Remote State Configuration:"
echo "--------------------------------------"
echo "The remote state is automatically configured in terragrunt.hcl"
echo "No manual backend configuration needed."
echo ""
echo "State Storage Details:"
echo "  Resource Group: $STATE_RG_NAME"
echo "  Storage Account: $STATE_STORAGE_NAME"
echo "  Container: $STATE_CONTAINER_NAME"
echo ""

if [[ -n "$GITHUB_ORG" && -n "$GITHUB_REPO" ]]; then
    echo "GitHub Actions Secrets to Configure:"
    echo "-------------------------------------"
    echo "AZURE_CLIENT_ID:       $APP_ID"
    echo "AZURE_TENANT_ID:       $TENANT_ID"
    echo "AZURE_SUBSCRIPTION_ID: $SUBSCRIPTION_ID"
    echo ""
    echo "Repository Variables to Configure:"
    echo "------------------------------------"
    echo "AZURE_SUBSCRIPTION_ID_DEV:     $SUBSCRIPTION_ID"
    echo "AZURE_SUBSCRIPTION_ID_STAGING: $SUBSCRIPTION_ID"
    echo "AZURE_SUBSCRIPTION_ID_PROD:    $SUBSCRIPTION_ID"
    echo ""
    echo "Add these as repository secrets in:"
    echo "https://github.com/$GITHUB_ORG/$GITHUB_REPO/settings/secrets/actions"
    echo ""
    echo "Add repository variables in:"
    echo "https://github.com/$GITHUB_ORG/$GITHUB_REPO/settings/variables/actions"
    echo ""
fi

echo "Next Steps:"
echo "-----------"
echo "1. Configure GitHub Actions secrets and variables if using CI/CD"
echo "2. Update environment-specific variables in *.tfvars files"
echo "3. Run: cd live/dev && terragrunt run-all init"
echo "4. Run: cd live/dev && terragrunt run-all plan"
echo "5. Run: cd live/dev && terragrunt run-all apply"
echo ""
echo "For other environments:"
echo "  cd live/staging && terragrunt run-all plan"
echo "  cd live/prod && terragrunt run-all plan"
echo ""
echo "To deploy specific components:"
echo "  cd live/dev && terragrunt run-all plan --terragrunt-include-dir networking"
echo "  cd live/dev && terragrunt run-all apply --terragrunt-include-dir networking"
echo ""