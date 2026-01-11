#------------------------------------------------------------------------------
# Production Environment - Storage
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/storage.hcl"
  expose = true
}

# Production uses GRS for geo-redundancy
inputs = {
  account_replication_type = "GRS"
  
  # Longer retention for production
  blob_retention_days      = 30
  container_retention_days = 30
}
