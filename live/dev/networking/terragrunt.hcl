#------------------------------------------------------------------------------
# Dev Environment - Networking
#------------------------------------------------------------------------------

include "root" {
  path = find_in_parent_folders()
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders())}/_envcommon/networking.hcl"
  expose = true
}

# Dev-specific overrides can be added here
inputs = {
  # Example: Override address space for dev
  # vnet_address_space = ["10.1.0.0/16"]
}
