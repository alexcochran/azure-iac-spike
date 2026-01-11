#------------------------------------------------------------------------------
# Azure Policy Module
# Deploys governance policies following Azure best practices
# Reference: https://learn.microsoft.com/en-us/azure/governance/policy/overview
#------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

#------------------------------------------------------------------------------
# Local Variables
#------------------------------------------------------------------------------

locals {
  scope = var.management_group_id != null ? var.management_group_id : "/subscriptions/${var.subscription_id}"
}

#------------------------------------------------------------------------------
# Built-in Policy Assignments
#------------------------------------------------------------------------------

# Allowed Locations
resource "azurerm_subscription_policy_assignment" "allowed_locations" {
  name                 = "policy-allowed-locations"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"
  description          = "Restrict resource deployment to approved regions"
  display_name         = "Allowed locations"

  parameters = jsonencode({
    listOfAllowedLocations = {
      value = var.allowed_locations
    }
  })
}

# Allowed VM SKUs
resource "azurerm_subscription_policy_assignment" "allowed_vm_skus" {
  name                 = "policy-allowed-vm-skus"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/cccc23c7-8427-4f53-ad12-b6a63eb452b3"
  description          = "Restrict VM sizes to approved SKUs"
  display_name         = "Allowed virtual machine size SKUs"

  parameters = jsonencode({
    listOfAllowedSKUs = {
      value = var.allowed_vm_skus
    }
  })
}

# Require tag on resource groups
resource "azurerm_subscription_policy_assignment" "require_tag_rg" {
  for_each = toset(var.required_tags)

  name                 = "policy-require-tag-${lower(each.value)}"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"
  description          = "Require ${each.value} tag on resource groups"
  display_name         = "Require ${each.value} tag on resource groups"

  parameters = jsonencode({
    tagName = {
      value = each.value
    }
  })
}

# Audit storage accounts not using HTTPS
resource "azurerm_subscription_policy_assignment" "storage_https" {
  count = var.enforce_https_storage ? 1 : 0

  name                 = "policy-storage-https"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9"
  description          = "Audit storage accounts that don't require HTTPS"
  display_name         = "Secure transfer to storage accounts should be enabled"
}

# Audit minimum TLS version
resource "azurerm_subscription_policy_assignment" "storage_tls" {
  count = var.enforce_tls_12 ? 1 : 0

  name                 = "policy-storage-tls"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/fe83a0eb-a853-422d-aff8-318dd2a4e414"
  description          = "Audit storage accounts with TLS version less than 1.2"
  display_name         = "Storage accounts should have minimum TLS version of TLS 1.2"
}

# Deny public IP addresses
resource "azurerm_subscription_policy_assignment" "deny_public_ip" {
  count = var.deny_public_ip ? 1 : 0

  name                 = "policy-deny-public-ip"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/6c112d4e-5bc7-47ae-a041-ea2d9dccd749"
  description          = "Deny creation of public IP addresses"
  display_name         = "Not allowed resource types - Public IP"
  enforce              = true

  parameters = jsonencode({
    listOfResourceTypesNotAllowed = {
      value = ["Microsoft.Network/publicIPAddresses"]
    }
  })
}

# Audit VMs without managed disks
resource "azurerm_subscription_policy_assignment" "vm_managed_disks" {
  name                 = "policy-vm-managed-disks"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/06a78e20-9358-41c9-923c-fb736d382a4d"
  description          = "Audit VMs that don't use managed disks"
  display_name         = "Audit VMs that do not use managed disks"
}

# Audit resources without diagnostic settings
resource "azurerm_subscription_policy_assignment" "diagnostic_settings" {
  name                 = "policy-diagnostic-settings"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/7f89b1eb-583c-429a-8828-af049802c1d9"
  description          = "Audit resources without diagnostic settings"
  display_name         = "Audit diagnostic setting"
}

#------------------------------------------------------------------------------
# Custom Policy Definitions
#------------------------------------------------------------------------------

# Require specific naming convention
resource "azurerm_policy_definition" "naming_convention" {
  name         = "policy-def-naming-convention"
  policy_type  = "Custom"
  mode         = "All"
  display_name = "Enforce resource naming convention"
  description  = "Resources must follow the organization naming convention"

  metadata = jsonencode({
    category = "Naming"
    version  = "1.0.0"
  })

  policy_rule = jsonencode({
    if = {
      allOf = [
        {
          field  = "type"
          equals = "Microsoft.Resources/subscriptions/resourceGroups"
        },
        {
          not = {
            field = "name"
            match = "rg-*-*-*-###"
          }
        }
      ]
    }
    then = {
      effect = "audit"
    }
  })
}

resource "azurerm_subscription_policy_assignment" "naming_convention" {
  name                 = "policy-naming-convention"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = azurerm_policy_definition.naming_convention.id
  description          = "Audit resources that don't follow naming convention"
  display_name         = "Audit naming convention compliance"
}
