#------------------------------------------------------------------------------
# Storage Account Module
# Deploys Azure Storage Account with security best practices
# Reference: https://learn.microsoft.com/en-us/azure/storage/common/storage-account-overview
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
  all_tags = merge(var.tags, {
    Module = "storage"
  })

  # Subresources for private endpoints
  private_endpoint_subresources = ["blob", "file", "queue", "table"]
}

#------------------------------------------------------------------------------
# Storage Account
#------------------------------------------------------------------------------

resource "azurerm_storage_account" "this" {
  name                            = var.storage_account_name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = var.account_tier
  account_replication_type        = var.account_replication_type
  account_kind                    = var.account_kind
  access_tier                     = var.access_tier
  min_tls_version                 = var.min_tls_version
  https_traffic_only_enabled      = var.enable_https_traffic_only
  allow_nested_items_to_be_public = var.allow_blob_public_access
  shared_access_key_enabled       = var.shared_access_key_enabled
  is_hns_enabled                  = var.enable_hierarchical_namespace
  public_network_access_enabled   = length(var.allowed_ip_ranges) > 0 || length(var.allowed_subnet_ids) > 0

  network_rules {
    default_action             = var.network_default_action
    bypass                     = ["AzureServices", "Logging", "Metrics"]
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  blob_properties {
    delete_retention_policy {
      days = var.blob_retention_days
    }
    container_delete_retention_policy {
      days = var.container_retention_days
    }
    versioning_enabled = var.enable_versioning
  }

  identity {
    type = "SystemAssigned"
  }

  tags = local.all_tags
}

#------------------------------------------------------------------------------
# Blob Containers
#------------------------------------------------------------------------------

resource "azurerm_storage_container" "containers" {
  for_each = var.containers

  name                  = each.key
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = each.value.access_type
}

#------------------------------------------------------------------------------
# File Shares
#------------------------------------------------------------------------------

resource "azurerm_storage_share" "shares" {
  for_each = var.file_shares

  name               = each.key
  storage_account_id = azurerm_storage_account.this.id
  quota              = each.value.quota
  access_tier        = each.value.access_tier
  enabled_protocol   = each.value.enabled_protocol
}

#------------------------------------------------------------------------------
# Private Endpoints
#------------------------------------------------------------------------------

resource "azurerm_private_endpoint" "blob" {
  count = var.enable_private_endpoint && var.private_endpoint_subnet_id != null ? 1 : 0

  name                = "${var.private_endpoint_name}-blob"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id
  tags                = local.all_tags

  private_service_connection {
    name                           = "psc-blob"
    private_connection_resource_id = azurerm_storage_account.this.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_ids.blob != null ? [1] : []
    content {
      name                 = "pdnszg-blob"
      private_dns_zone_ids = [var.private_dns_zone_ids.blob]
    }
  }
}

resource "azurerm_private_endpoint" "file" {
  count = var.enable_private_endpoint && var.private_endpoint_subnet_id != null && length(var.file_shares) > 0 ? 1 : 0

  name                = "${var.private_endpoint_name}-file"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id
  tags                = local.all_tags

  private_service_connection {
    name                           = "psc-file"
    private_connection_resource_id = azurerm_storage_account.this.id
    subresource_names              = ["file"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_dns_zone_ids.file != null ? [1] : []
    content {
      name                 = "pdnszg-file"
      private_dns_zone_ids = [var.private_dns_zone_ids.file]
    }
  }
}

#------------------------------------------------------------------------------
# Diagnostic Settings
#------------------------------------------------------------------------------

resource "azurerm_monitor_diagnostic_setting" "storage" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "diag-${var.storage_account_name}"
  target_resource_id         = azurerm_storage_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  metric {
    category = "Transaction"
    enabled  = true
  }

  metric {
    category = "Capacity"
    enabled  = true
  }
}

resource "azurerm_monitor_diagnostic_setting" "blob" {
  count = var.log_analytics_workspace_id != null ? 1 : 0

  name                       = "diag-${var.storage_account_name}-blob"
  target_resource_id         = "${azurerm_storage_account.this.id}/blobServices/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "StorageRead"
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }

  metric {
    category = "Transaction"
    enabled  = true
  }

  metric {
    category = "Capacity"
    enabled  = true
  }
}
