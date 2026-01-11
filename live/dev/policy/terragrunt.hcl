#------------------------------------------------------------------------------
# Dev Environment - Policy
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/policy.hcl"
  expose = true
}

# Dev-specific overrides
inputs = {
  # Don't deny public IPs in dev
  deny_public_ip = false
}
