#------------------------------------------------------------------------------
# Dev Environment - Key Vault
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/keyvault.hcl"
  expose = true
}

# Dev-specific overrides
inputs = {
  # Disable purge protection in dev for easier cleanup
  purge_protection_enabled = false
}
