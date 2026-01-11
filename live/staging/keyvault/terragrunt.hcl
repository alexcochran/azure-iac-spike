#------------------------------------------------------------------------------
# Staging Environment - Key Vault
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/keyvault.hcl"
  expose = true
}

# Staging mirrors production settings
inputs = {
  purge_protection_enabled = true
}
