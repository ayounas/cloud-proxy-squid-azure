terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
    azapi = {
      source = "azure/azapi"
    }
  }

  backend "azurerm" {
    # Backend configuration is provided via backend-config arguments during init
    # e.g. terraform init -backend-config="resource_group_name=rg-tfstate" ...
  }
}

provider "azurerm" {
  features {}
  # Ensure the provider uses OIDC auth when running in GitHub Actions, but allow CLI auth for manual runs
  use_oidc = var.use_oidc
}

provider "azapi" {
  use_oidc = var.use_oidc
}
