variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_shared_image_gallery" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  description         = "Squid Proxy Image Gallery"
  tags                = var.tags
}

resource "azurerm_shared_image" "squid" {
  name                = "azure-linux-squid"
  gallery_name        = azurerm_shared_image_gallery.this.name
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"

  identifier {
    publisher = "Contoso"
    offer     = "SquidProxy"
    sku       = "AzureLinux-2"
  }
  
  description = "Base Azure Linux image with pre-installed Squid Proxy"
  hyper_v_generation = "V2"
  tags = var.tags
}

output "gallery_id" { value = azurerm_shared_image_gallery.this.id }
output "gallery_name" { value = azurerm_shared_image_gallery.this.name }
output "image_id" { value = azurerm_shared_image.squid.id }
