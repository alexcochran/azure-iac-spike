#!/bin/bash
#------------------------------------------------------------------------------
# Azure Infrastructure Bootstrap Script
# Creates the initial resources needed for Terraform state management
# and configures Azure AD for GitHub Actions OIDC authentication
#------------------------------------------------------------------------------

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
LOCATION="${LOCATION:-westus2}"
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

Bootstrap Azure infrastructure for Terraform.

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
# Create Resource Group for Terraform State
#------------------------------------------------------------------------------

STATE_RG_NAME="rg-terraform-state-${ORG_PREFIX}"
STATE_STORAGE_NAME="st${ORG_PREFIX}tfstate$(echo $SUBSCRIPTION_ID | cut -c1-8)"
STATE_CONTAINER_NAME="tfstate"

log_info "Creating resource group for Terraform state: $STATE_RG_NAME"
az group create \
    --name "$STATE_RG_NAME" \
    --location "$LOCATION" \
    --tags "Purpose=TerraformState" "ManagedBy=Bootstrap" \
    --output none

#------------------------------------------------------------------------------
# Create Storage Account for Terraform State
#------------------------------------------------------------------------------

log_info "Creating storage account for Terraform state: $STATE_STORAGE_NAME"
az storage account create \
    --name "$STATE_STORAGE_NAME" \
    --resource-group "$STATE_RG_NAME" \
    --location "$LOCATION" \
    --sku Standard_GRS \
    --kind StorageV2 \
    --https-only true \
    --min-tls-version TLS1_2 \
    --allow-blob-public-access false \
    --tags "Purpose=TerraformState" "ManagedBy=Bootstrap" \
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
    APP_NAME="sp-github-${GITHUB_REPO}-terraform"
    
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
    --name "terraform-state-lock" \
    --resource-group "$STATE_RG_NAME" \
    --lock-type CanNotDelete \
    --notes "Prevents accidental deletion of Terraform state" \
    --output none

#------------------------------------------------------------------------------
# Output Configuration
#------------------------------------------------------------------------------

echo ""
echo "============================================================"
echo "Bootstrap Complete!"
echo "============================================================"
echo ""
echo "Terraform Backend Configuration:"
echo "--------------------------------"
echo "backend \"azurerm\" {"
echo "  resource_group_name  = \"$STATE_RG_NAME\""
echo "  storage_account_name = \"$STATE_STORAGE_NAME\""
echo "  container_name       = \"$STATE_CONTAINER_NAME\""
echo "  key                  = \"<environment>/terraform.tfstate\""
echo "}"
echo ""

if [[ -n "$GITHUB_ORG" && -n "$GITHUB_REPO" ]]; then
    echo "GitHub Actions Secrets to Configure:"
    echo "-------------------------------------"
    echo "AZURE_CLIENT_ID:       $APP_ID"
    echo "AZURE_TENANT_ID:       $TENANT_ID"
    echo "AZURE_SUBSCRIPTION_ID: $SUBSCRIPTION_ID"
    echo ""
    echo "Add these as repository secrets in:"
    echo "https://github.com/$GITHUB_ORG/$GITHUB_REPO/settings/secrets/actions"
    echo ""
fi

echo "Next Steps:"
echo "-----------"
echo "1. Update environments/*/main.tf with the backend configuration above"
echo "2. Configure GitHub Actions secrets if using CI/CD"
echo "3. Run: cd environments/dev && terraform init && terraform plan"
echo ""
