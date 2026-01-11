#------------------------------------------------------------------------------
# Input Variables
#------------------------------------------------------------------------------

variable "workload" {
  description = "The workload or application name (e.g., 'shared', 'webapp', 'data')"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.workload))
    error_message = "Workload name must be lowercase alphanumeric with hyphens only."
  }
}

variable "environment" {
  description = "Environment abbreviation (dev, stg, prd)"
  type        = string

  validation {
    condition     = contains(["dev", "stg", "prd", "sbx", "tst"], var.environment)
    error_message = "Environment must be one of: dev, stg, prd, sbx, tst."
  }
}

variable "region" {
  description = "Azure region name (e.g., 'eastus', 'westeurope')"
  type        = string
}

variable "instance" {
  description = "Instance number for multiple resources (e.g., '001', '002')"
  type        = string
  default     = "001"

  validation {
    condition     = can(regex("^[0-9]{3}$", var.instance))
    error_message = "Instance must be a 3-digit number (e.g., '001')."
  }
}

variable "org_prefix" {
  description = "Organization prefix for globally unique resources (3-5 chars)"
  type        = string
  default     = ""

  validation {
    condition     = var.org_prefix == "" || can(regex("^[a-z]{3,5}$", var.org_prefix))
    error_message = "Organization prefix must be 3-5 lowercase letters."
  }
}
