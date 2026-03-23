variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "load_balancer_frontend_ip_configuration_id" {
  type = string
}
variable "nat_ip_configuration_subnet_id" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_private_link_service" "this" {
  name                                        = var.name
  location                                    = var.location
  resource_group_name                         = var.resource_group_name
  load_balancer_frontend_ip_configuration_ids = [var.load_balancer_frontend_ip_configuration_id]

  nat_ip_configuration {
    name      = "primary-nat"
    primary   = true
    subnet_id = var.nat_ip_configuration_subnet_id
  }

  visibility_subscription_ids = []

  tags = var.tags
}

output "id" { value = azurerm_private_link_service.this.id }
output "alias" { value = azurerm_private_link_service.this.alias }
