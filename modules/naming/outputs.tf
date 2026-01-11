#------------------------------------------------------------------------------
# Output - Resource Names Following CAF Conventions
#------------------------------------------------------------------------------

# Management & Governance
output "resource_group" {
  description = "Resource group name: rg-{workload}-{env}-{region}-{instance}"
  value       = "rg-${local.base_suffix}"
}

output "management_group" {
  description = "Management group name: mg-{workload}-{env}"
  value       = "mg-${var.workload}-${var.environment}"
}

output "policy_definition" {
  description = "Policy definition name: policy-{workload}-{env}"
  value       = "policy-${var.workload}-${var.environment}"
}

output "resource_group_lock" {
  description = "Resource lock name: lock-{workload}-{env}-{region}"
  value       = "lock-${var.workload}-${var.environment}-${local.region_short}"
}

# Networking
output "virtual_network" {
  description = "Virtual network name: vnet-{workload}-{env}-{region}-{instance}"
  value       = "vnet-${local.base_suffix}"
}

output "subnet" {
  description = "Subnet name prefix: snet-{purpose}"
  value       = "snet"
}

output "network_security_group" {
  description = "NSG name: nsg-{workload}-{env}-{region}-{instance}"
  value       = "nsg-${local.base_suffix}"
}

output "route_table" {
  description = "Route table name: rt-{workload}-{env}-{region}-{instance}"
  value       = "rt-${local.base_suffix}"
}

output "application_gateway" {
  description = "Application gateway name: agw-{workload}-{env}-{region}-{instance}"
  value       = "agw-${local.base_suffix}"
}

output "load_balancer_internal" {
  description = "Internal load balancer name: lbi-{workload}-{env}-{region}-{instance}"
  value       = "lbi-${local.base_suffix}"
}

output "load_balancer_external" {
  description = "External load balancer name: lbe-{workload}-{env}-{region}-{instance}"
  value       = "lbe-${local.base_suffix}"
}

output "public_ip" {
  description = "Public IP name: pip-{workload}-{env}-{region}-{instance}"
  value       = "pip-${local.base_suffix}"
}

output "nat_gateway" {
  description = "NAT gateway name: ng-{workload}-{env}-{region}-{instance}"
  value       = "ng-${local.base_suffix}"
}

output "private_endpoint" {
  description = "Private endpoint name prefix: pep-{resource}"
  value       = "pep"
}

output "private_dns_zone" {
  description = "Private DNS zone name prefix: pdnsz-{zone}"
  value       = "pdnsz"
}

output "firewall" {
  description = "Azure Firewall name: afw-{workload}-{env}-{region}-{instance}"
  value       = "afw-${local.base_suffix}"
}

output "firewall_policy" {
  description = "Firewall policy name: afwp-{workload}-{env}-{region}-{instance}"
  value       = "afwp-${local.base_suffix}"
}

output "bastion" {
  description = "Bastion host name: bas-{workload}-{env}-{region}-{instance}"
  value       = "bas-${local.base_suffix}"
}

output "vpn_gateway" {
  description = "VPN gateway name: vpng-{workload}-{env}-{region}-{instance}"
  value       = "vpng-${local.base_suffix}"
}

output "expressroute_gateway" {
  description = "ExpressRoute gateway name: ergw-{workload}-{env}-{region}-{instance}"
  value       = "ergw-${local.base_suffix}"
}

output "virtual_network_gateway" {
  description = "Virtual network gateway name: vgw-{workload}-{env}-{region}-{instance}"
  value       = "vgw-${local.base_suffix}"
}

output "local_network_gateway" {
  description = "Local network gateway name: lgw-{workload}-{env}-{region}-{instance}"
  value       = "lgw-${local.base_suffix}"
}

output "network_watcher" {
  description = "Network watcher name: nw-{workload}-{env}-{region}-{instance}"
  value       = "nw-${local.base_suffix}"
}

# Security & Identity
output "key_vault" {
  description = "Key vault name: kv-{workload}-{env}-{region}-{instance} (max 24 chars)"
  value       = substr("kv-${var.workload}-${var.environment}-${local.region_short}-${var.instance}", 0, 24)
}

output "managed_identity" {
  description = "Managed identity name: id-{workload}-{env}-{region}-{instance}"
  value       = "id-${local.base_suffix}"
}

output "application_security_group" {
  description = "Application security group name: asg-{workload}-{env}-{region}-{instance}"
  value       = "asg-${local.base_suffix}"
}

# Storage (globally unique - no hyphens allowed)
output "storage_account" {
  description = "Storage account name: st{org}{workload}{env}{region}{instance} (max 24 chars, no hyphens)"
  value       = substr(replace(lower("st${local.unique_suffix}"), "-", ""), 0, 24)
}

output "storage_container" {
  description = "Storage container name prefix"
  value       = "sc-${var.workload}-${var.environment}"
}

# Monitoring & Logging
output "log_analytics_workspace" {
  description = "Log Analytics workspace name: log-{workload}-{env}-{region}-{instance}"
  value       = "log-${local.base_suffix}"
}

output "application_insights" {
  description = "Application Insights name: appi-{workload}-{env}-{region}-{instance}"
  value       = "appi-${local.base_suffix}"
}

output "action_group" {
  description = "Action group name: ag-{workload}-{env}-{region}-{instance}"
  value       = "ag-${local.base_suffix}"
}

output "alert_rule" {
  description = "Alert rule name prefix: ar-{type}"
  value       = "ar"
}

output "diagnostic_setting" {
  description = "Diagnostic setting name prefix: diag-{resource}"
  value       = "diag"
}

output "automation_account" {
  description = "Automation account name: aa-{workload}-{env}-{region}-{instance}"
  value       = "aa-${local.base_suffix}"
}

# Compute
output "virtual_machine" {
  description = "Virtual machine name: vm-{workload}-{env}-{region}-{instance} (max 15 chars for Windows)"
  value       = substr("vm-${var.workload}-${var.environment}-${var.instance}", 0, 15)
}

output "virtual_machine_scale_set" {
  description = "VMSS name: vmss-{workload}-{env}-{region}-{instance}"
  value       = "vmss-${local.base_suffix}"
}

output "availability_set" {
  description = "Availability set name: avail-{workload}-{env}-{region}-{instance}"
  value       = "avail-${local.base_suffix}"
}

output "disk" {
  description = "Managed disk name prefix: disk-{vm}-{type}"
  value       = "disk"
}

output "network_interface" {
  description = "Network interface name prefix: nic-{instance}-{vm}"
  value       = "nic"
}

# Containers
output "container_registry" {
  description = "Container registry name: cr{org}{workload}{env}{region}{instance} (max 50 chars, no hyphens)"
  value       = substr(replace(lower("cr${local.unique_suffix}"), "-", ""), 0, 50)
}

output "kubernetes_cluster" {
  description = "AKS cluster name: aks-{workload}-{env}-{region}-{instance}"
  value       = "aks-${local.base_suffix}"
}

output "container_instance" {
  description = "Container instance name: ci-{workload}-{env}-{region}-{instance}"
  value       = "ci-${local.base_suffix}"
}

# Databases
output "sql_server" {
  description = "SQL server name: sql-{workload}-{env}-{region}-{instance}"
  value       = "sql-${local.base_suffix}"
}

output "sql_database" {
  description = "SQL database name: sqldb-{workload}-{env}-{region}-{instance}"
  value       = "sqldb-${local.base_suffix}"
}

output "cosmos_db" {
  description = "Cosmos DB name: cosmos-{workload}-{env}-{region}-{instance}"
  value       = "cosmos-${local.base_suffix}"
}

output "redis_cache" {
  description = "Redis cache name: redis-{workload}-{env}-{region}-{instance}"
  value       = "redis-${local.base_suffix}"
}

# App Services
output "app_service_plan" {
  description = "App service plan name: asp-{workload}-{env}-{region}-{instance}"
  value       = "asp-${local.base_suffix}"
}

output "app_service" {
  description = "App service name: app-{workload}-{env}-{region}-{instance}"
  value       = "app-${local.base_suffix}"
}

output "function_app" {
  description = "Function app name: func-{workload}-{env}-{region}-{instance}"
  value       = "func-${local.base_suffix}"
}

output "static_web_app" {
  description = "Static web app name: stapp-{workload}-{env}-{region}-{instance}"
  value       = "stapp-${local.base_suffix}"
}

# Integration
output "service_bus_namespace" {
  description = "Service bus namespace name: sb-{workload}-{env}-{region}-{instance}"
  value       = "sb-${local.base_suffix}"
}

output "event_hub_namespace" {
  description = "Event hub namespace name: evhns-{workload}-{env}-{region}-{instance}"
  value       = "evhns-${local.base_suffix}"
}

output "event_grid_topic" {
  description = "Event grid topic name: evgt-{workload}-{env}-{region}-{instance}"
  value       = "evgt-${local.base_suffix}"
}

output "logic_app" {
  description = "Logic app name: logic-{workload}-{env}-{region}-{instance}"
  value       = "logic-${local.base_suffix}"
}

output "api_management" {
  description = "API management name: apim-{workload}-{env}-{region}-{instance}"
  value       = "apim-${local.base_suffix}"
}

# Data & Analytics
output "data_factory" {
  description = "Data factory name: adf-{workload}-{env}-{region}-{instance}"
  value       = "adf-${local.base_suffix}"
}

output "synapse_workspace" {
  description = "Synapse workspace name: syn-{workload}-{env}-{region}-{instance}"
  value       = "syn-${local.base_suffix}"
}

output "databricks_workspace" {
  description = "Databricks workspace name: dbw-{workload}-{env}-{region}-{instance}"
  value       = "dbw-${local.base_suffix}"
}

# Recovery
output "recovery_services_vault" {
  description = "Recovery services vault name: rsv-{workload}-{env}-{region}-{instance}"
  value       = "rsv-${local.base_suffix}"
}

output "backup_policy" {
  description = "Backup policy name prefix: bp-{type}"
  value       = "bp"
}

#------------------------------------------------------------------------------
# Utility Outputs
#------------------------------------------------------------------------------

output "base_suffix" {
  description = "Base naming suffix for custom resources"
  value       = local.base_suffix
}

output "unique_suffix" {
  description = "Globally unique suffix (no hyphens)"
  value       = local.unique_suffix
}

output "region_short" {
  description = "Abbreviated region code"
  value       = local.region_short
}

output "tags" {
  description = "Standard resource tags"
  value = {
    Environment = var.environment
    Workload    = var.workload
    Region      = var.region
    ManagedBy   = "Terraform"
  }
}
