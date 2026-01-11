#------------------------------------------------------------------------------
# Production Environment - Log Analytics
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/log-analytics.hcl"
  expose = true
}

# Production-specific overrides - longer retention for compliance
inputs = {
  retention_in_days = 365
  
  enable_solutions = [
    "SecurityCenterFree",
    "AzureActivity",
    "ChangeTracking",
    "Updates",
    "VMInsights",
    "ServiceMap"
  ]
}
