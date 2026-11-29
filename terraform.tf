# ----------------------
# TERRAFORM REQUIREMENTS
# ----------------------
terraform {
  # Terraform version
  required_version = ">= 1.17.0" # Not tested on Terraform version below 1.17.0, but will probably work.

  # Provider versions
  required_providers {
    azurerm = {
      version = ">= 5.15" # Not tested on provider version below 5.15, but will probably work.
    }
    azapi = {
      source  = "Azure/azapi"
      version = ">= 2.14" # Used for MCP servers. Not tested on provider version below 2.14, but will probably work.
    }
    azuread = {
      version = ">= 3.10" # Not tested on provider version below 3.10, but will probably work.
    }
  }
}
