#------------------------------------------------------------------------------
# Azure Naming Module
# Implements Microsoft Cloud Adoption Framework (CAF) naming conventions
# Pattern: {resource-type}-{workload}-{environment}-{region}-{instance}
# Reference: https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/azure-best-practices/resource-abbreviations
#------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"
}

#------------------------------------------------------------------------------
# Local Variables - Region Abbreviations (Microsoft Geo-codes)
#------------------------------------------------------------------------------

locals {
  # Microsoft recommended region abbreviations
  region_abbreviations = {
    # Americas
    "eastus"             = "eus"
    "eastus2"            = "eus2"
    "westus"             = "wus"
    "westus2"            = "wus2"
    "westus3"            = "wus3"
    "centralus"          = "cus"
    "northcentralus"     = "ncus"
    "southcentralus"     = "scus"
    "westcentralus"      = "wcus"
    "canadacentral"      = "cac"
    "canadaeast"         = "cae"
    "brazilsouth"        = "brs"
    # Europe
    "northeurope"        = "neu"
    "westeurope"         = "weu"
    "uksouth"            = "uks"
    "ukwest"             = "ukw"
    "francecentral"      = "frc"
    "francesouth"        = "frs"
    "switzerlandnorth"   = "szn"
    "switzerlandwest"    = "szw"
    "germanywestcentral" = "gwc"
    "norwayeast"         = "noe"
    "norwaywest"         = "now"
    "swedencentral"      = "sec"
    # Asia Pacific
    "eastasia"           = "ea"
    "southeastasia"      = "sea"
    "australiaeast"      = "ae"
    "australiasoutheast" = "ase"
    "australiacentral"   = "ac"
    "japaneast"          = "jpe"
    "japanwest"          = "jpw"
    "koreacentral"       = "krc"
    "koreasouth"         = "krs"
    "centralindia"       = "inc"
    "southindia"         = "ins"
    "westindia"          = "inw"
    # Middle East & Africa
    "uaenorth"           = "uan"
    "uaecentral"         = "uac"
    "southafricanorth"   = "san"
    "southafricawest"    = "saw"
    "qatarcentral"       = "qac"
    "israelcentral"      = "ilc"
  }

  # Get region abbreviation or use first 3 chars if not mapped
  region_short = lookup(local.region_abbreviations, var.region, substr(var.region, 0, 4))

  # Base name components
  base_suffix = "${var.workload}-${var.environment}-${local.region_short}-${var.instance}"

  # For globally unique resources, include org prefix
  unique_suffix = var.org_prefix != "" ? "${var.org_prefix}${var.workload}${var.environment}${local.region_short}${var.instance}" : "${var.workload}${var.environment}${local.region_short}${var.instance}"
}
