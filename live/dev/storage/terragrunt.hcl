#------------------------------------------------------------------------------
# Dev Environment - Storage
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/storage.hcl"
  expose = true
}

# Dev-specific overrides
inputs = {
  # Use LRS for dev to reduce costs
  account_replication_type = "LRS"
}
