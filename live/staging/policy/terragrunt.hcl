#------------------------------------------------------------------------------
# Staging Environment - Policy
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/policy.hcl"
  expose = true
}

# Staging mirrors production policies
inputs = {
  deny_public_ip = false  # Still allow for testing
}
