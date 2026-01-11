#------------------------------------------------------------------------------
# Log Analytics Workspace Module
# Deploys centralized logging and monitoring infrastructure
# Reference: https://learn.microsoft.com/en-us/azure/azure-monitor/logs/log-analytics-workspace-overview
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
    Module = "log-analytics"
  })

  # Solution publisher mappings
  solution_publishers = {
    "SecurityCenterFree"     = "Microsoft"
    "Security"               = "Microsoft"
    "AzureActivity"          = "Microsoft"
    "ChangeTracking"         = "Microsoft"
    "Updates"                = "Microsoft"
    "VMInsights"             = "Microsoft"
    "ServiceMap"             = "Microsoft"
    "InfrastructureInsights" = "Microsoft"
    "ContainerInsights"      = "Microsoft"
    "KeyVaultAnalytics"      = "Microsoft"
    "AzureAutomation"        = "Microsoft"
    "SQLAssessment"          = "Microsoft"
    "AntiMalware"            = "Microsoft"
    "NetworkMonitoring"      = "Microsoft"
  }
}

#------------------------------------------------------------------------------
# Log Analytics Workspace
#------------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "this" {
  name                = var.workspace_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  retention_in_days   = var.retention_in_days
  daily_quota_gb      = var.daily_quota_gb

  # Enable features
  internet_ingestion_enabled = true
  internet_query_enabled     = true

  tags = local.all_tags
}

#------------------------------------------------------------------------------
# Log Analytics Solutions
#------------------------------------------------------------------------------

resource "azurerm_log_analytics_solution" "solutions" {
  for_each = toset(var.enable_solutions)

  solution_name         = each.value
  workspace_resource_id = azurerm_log_analytics_workspace.this.id
  workspace_name        = azurerm_log_analytics_workspace.this.name
  resource_group_name   = var.resource_group_name
  location              = var.location

  plan {
    publisher = lookup(local.solution_publishers, each.value, "Microsoft")
    product   = "OMSGallery/${each.value}"
  }

  tags = local.all_tags
}

#------------------------------------------------------------------------------
# Automation Account (for Update Management, Change Tracking)
#------------------------------------------------------------------------------

resource "azurerm_automation_account" "this" {
  count = var.enable_automation_account ? 1 : 0

  name                = var.automation_account_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = "Basic"
  tags                = local.all_tags

  identity {
    type = "SystemAssigned"
  }
}

# Link automation account to workspace
resource "azurerm_log_analytics_linked_service" "automation" {
  count = var.enable_automation_account ? 1 : 0

  resource_group_name = var.resource_group_name
  workspace_id        = azurerm_log_analytics_workspace.this.id
  read_access_id      = azurerm_automation_account.this[0].id
}

#------------------------------------------------------------------------------
# Data Collection Rules (for Azure Monitor Agent)
#------------------------------------------------------------------------------

resource "azurerm_monitor_data_collection_rule" "vm_insights" {
  name                = "dcr-vminsights-${var.workspace_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.all_tags

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.this.id
      name                  = "la-destination"
    }
  }

  data_flow {
    streams      = ["Microsoft-InsightsMetrics"]
    destinations = ["la-destination"]
  }

  data_flow {
    streams      = ["Microsoft-Perf"]
    destinations = ["la-destination"]
  }

  data_sources {
    performance_counter {
      name                          = "perfcounter-datasource"
      streams                       = ["Microsoft-Perf", "Microsoft-InsightsMetrics"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "\\Processor Information(_Total)\\% Processor Time",
        "\\Processor Information(_Total)\\% Privileged Time",
        "\\Processor Information(_Total)\\% User Time",
        "\\Processor Information(_Total)\\Processor Frequency",
        "\\System\\Processes",
        "\\Process(_Total)\\Thread Count",
        "\\Process(_Total)\\Handle Count",
        "\\System\\System Up Time",
        "\\System\\Context Switches/sec",
        "\\System\\Processor Queue Length",
        "\\Memory\\% Committed Bytes In Use",
        "\\Memory\\Available Bytes",
        "\\Memory\\Committed Bytes",
        "\\Memory\\Cache Bytes",
        "\\Memory\\Pool Paged Bytes",
        "\\Memory\\Pool Nonpaged Bytes",
        "\\Memory\\Pages/sec",
        "\\Memory\\Page Faults/sec",
        "\\Process(_Total)\\Working Set",
        "\\Process(_Total)\\Working Set - Private",
        "\\LogicalDisk(_Total)\\% Disk Time",
        "\\LogicalDisk(_Total)\\% Disk Read Time",
        "\\LogicalDisk(_Total)\\% Disk Write Time",
        "\\LogicalDisk(_Total)\\% Idle Time",
        "\\LogicalDisk(_Total)\\Disk Bytes/sec",
        "\\LogicalDisk(_Total)\\Disk Read Bytes/sec",
        "\\LogicalDisk(_Total)\\Disk Write Bytes/sec",
        "\\LogicalDisk(_Total)\\Disk Transfers/sec",
        "\\LogicalDisk(_Total)\\Disk Reads/sec",
        "\\LogicalDisk(_Total)\\Disk Writes/sec",
        "\\LogicalDisk(_Total)\\Avg. Disk sec/Transfer",
        "\\LogicalDisk(_Total)\\Avg. Disk sec/Read",
        "\\LogicalDisk(_Total)\\Avg. Disk sec/Write",
        "\\LogicalDisk(_Total)\\Avg. Disk Queue Length",
        "\\LogicalDisk(_Total)\\Avg. Disk Read Queue Length",
        "\\LogicalDisk(_Total)\\Avg. Disk Write Queue Length",
        "\\LogicalDisk(_Total)\\% Free Space",
        "\\LogicalDisk(_Total)\\Free Megabytes",
        "\\Network Interface(*)\\Bytes Total/sec",
        "\\Network Interface(*)\\Bytes Sent/sec",
        "\\Network Interface(*)\\Bytes Received/sec",
        "\\Network Interface(*)\\Packets/sec",
        "\\Network Interface(*)\\Packets Sent/sec",
        "\\Network Interface(*)\\Packets Received/sec",
        "\\Network Interface(*)\\Packets Outbound Errors",
        "\\Network Interface(*)\\Packets Received Errors"
      ]
    }
  }
}

# Security event collection
resource "azurerm_monitor_data_collection_rule" "security" {
  name                = "dcr-security-${var.workspace_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.all_tags

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.this.id
      name                  = "la-security-destination"
    }
  }

  data_flow {
    streams      = ["Microsoft-SecurityEvent"]
    destinations = ["la-security-destination"]
  }

  data_sources {
    windows_event_log {
      name    = "securityevents-datasource"
      streams = ["Microsoft-SecurityEvent"]
      x_path_queries = [
        "Security!*[System[(EventID=1) or (EventID=299) or (EventID=300) or (EventID=324)]]",
        "Security!*[System[(EventID=4624) or (EventID=4625) or (EventID=4634) or (EventID=4647)]]",
        "Security!*[System[(EventID=4648) or (EventID=4672) or (EventID=4720) or (EventID=4722)]]",
        "Security!*[System[(EventID=4723) or (EventID=4724) or (EventID=4725) or (EventID=4726)]]",
        "Security!*[System[(EventID=4727) or (EventID=4728) or (EventID=4729) or (EventID=4730)]]",
        "Security!*[System[(EventID=4731) or (EventID=4732) or (EventID=4733) or (EventID=4734)]]",
        "Security!*[System[(EventID=4735) or (EventID=4737) or (EventID=4738) or (EventID=4740)]]",
        "Security!*[System[(EventID=4741) or (EventID=4742) or (EventID=4743) or (EventID=4744)]]"
      ]
    }
  }
}

#------------------------------------------------------------------------------
# RBAC Role Assignments
#------------------------------------------------------------------------------

# Log Analytics Reader role
resource "azurerm_role_assignment" "la_reader" {
  for_each = toset(var.reader_object_ids)

  scope                = azurerm_log_analytics_workspace.this.id
  role_definition_name = "Log Analytics Reader"
  principal_id         = each.value
}

# Log Analytics Contributor role
resource "azurerm_role_assignment" "la_contributor" {
  for_each = toset(var.contributor_object_ids)

  scope                = azurerm_log_analytics_workspace.this.id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = each.value
}
