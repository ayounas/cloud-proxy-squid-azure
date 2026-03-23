variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "subnet_id" {
  type = string
}
variable "private_link_service_id" {
  type = string
}
variable "private_link_service_alias" { 
  type = string 
  default = null 
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_private_endpoint" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id

  private_service_connection {
    name                           = "${var.name}-connection"
    private_connection_resource_id = var.private_link_service_id
    private_connection_resource_alias = var.private_link_service_alias
    is_manual_connection           = false
  }

  tags = var.tags
}

output "id" { value = azurerm_private_endpoint.this.id }
output "private_ip_address" { 
  value = azurerm_private_endpoint.this.private_service_connection[0].private_ip_address 
}
