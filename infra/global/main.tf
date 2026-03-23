# This module is meant to be run ONCE manually to bootstrap the remote state.
# It should not use remote state itself (local state is fine here, or store it securely).
provider "azurerm" {
  features {}
}

variable "location" {
  default = "eastus"
}

variable "tfstate_rg_name" {
  default = "rg-tfstate-global"
}

variable "tfstate_sa_name" {
  default = "stsasquidtfstate" # Must be globally unique
}

resource "azurerm_resource_group" "tfstate" {
  name     = var.tfstate_rg_name
  location = var.location
}

resource "azurerm_storage_account" "tfstate" {
  name                     = var.tfstate_sa_name
  resource_group_name      = azurerm_resource_group.tfstate.name
  location                 = azurerm_resource_group.tfstate.location
  account_tier             = "Standard"
  account_replication_type = "GRS"

  # Recommended for state files
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true
  
  tags = {
    Role = "Terraform-State"
  }
}

resource "azurerm_storage_container" "tfstate_squid" {
  name                  = "tfstate-squid"
  storage_account_name  = azurerm_storage_account.tfstate.name
  container_access_type = "private"
}

output "storage_account_name" {
  value = azurerm_storage_account.tfstate.name
}

output "container_name" {
  value = azurerm_storage_container.tfstate_squid.name
}

output "resource_group_name" {
  value = azurerm_resource_group.tfstate.name
}
