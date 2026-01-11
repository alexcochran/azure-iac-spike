#------------------------------------------------------------------------------
# Dev Environment - Log Analytics
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/log-analytics.hcl"
  expose = true
}

# Dev-specific overrides can be added here
inputs = {
  # Minimal retention for dev to reduce costs
  retention_in_days = 30
}
