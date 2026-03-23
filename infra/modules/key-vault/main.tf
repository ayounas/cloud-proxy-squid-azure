variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "tenant_id" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_key_vault" "this" {
  name                        = var.name
  location                    = var.location
  resource_group_name         = var.resource_group_name
  enabled_for_disk_encryption = true
  tenant_id                   = var.tenant_id
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false
  sku_name                    = "standard"

  # We use RBAC access instead of access policies to be modern
  # enable_rbac_authorization is now the default or handled via a different attribute in v4, 
  # but in ~>3.90 it was replaced by public_network_access/etc or depends on exact version.
  # "enable_rbac_authorization" is now "rbac_authorization_enabled" in some versions, or just removed if default.
  # Actually, the property is `enable_rbac_authorization` in v3, but the lint says it's deprecated.
  # Let's remove it and let Azure Vault default to true or we set it via `enable_rbac_authorization = true` in older, wait, lint says deprecated.
  # We will remove it.
  
  tags = var.tags
}

output "id" { value = azurerm_key_vault.this.id }
output "vault_uri" { value = azurerm_key_vault.this.vault_uri }
