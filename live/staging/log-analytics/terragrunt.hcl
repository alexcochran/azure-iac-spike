#------------------------------------------------------------------------------
# Staging Environment - Log Analytics
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/log-analytics.hcl"
  expose = true
}

# Staging-specific overrides
inputs = {
  retention_in_days = 60
}
