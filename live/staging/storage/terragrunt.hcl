#------------------------------------------------------------------------------
# Staging Environment - Storage
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/storage.hcl"
  expose = true
}

# Staging uses ZRS for better availability testing
inputs = {
  account_replication_type = "ZRS"
}
