#------------------------------------------------------------------------------
# Production Environment - Key Vault
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/keyvault.hcl"
  expose = true
}

# Production requires strict security settings
inputs = {
  sku_name                   = "premium"
  purge_protection_enabled   = true
  soft_delete_retention_days = 90
}
