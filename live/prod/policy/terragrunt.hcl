#------------------------------------------------------------------------------
# Production Environment - Policy
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/policy.hcl"
  expose = true
}

# Production enforces strict policies
inputs = {
  deny_public_ip        = true
  enforce_https_storage = true
  enforce_tls_12        = true
}
