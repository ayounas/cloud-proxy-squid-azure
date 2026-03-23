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
variable "private_ip_address" {
  type    = string
  default = null
}
variable "enable_public_ip" {
  type    = bool
  default = false
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_public_ip" "this" {
  count               = var.enable_public_ip ? 1 : 0
  name                = "${var.name}-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_lb" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  frontend_ip_configuration {
    name                          = "proxy-frontend"
    subnet_id                     = var.enable_public_ip ? null : var.subnet_id
    private_ip_address_allocation = var.enable_public_ip ? null : (var.private_ip_address != null ? "Static" : "Dynamic")
    private_ip_address            = var.enable_public_ip ? null : var.private_ip_address
    public_ip_address_id          = var.enable_public_ip ? azurerm_public_ip.this[0].id : null
  }

  tags = var.tags
}

resource "azurerm_lb_backend_address_pool" "this" {
  name            = "proxy-backend"
  loadbalancer_id = azurerm_lb.this.id
}

resource "azurerm_lb_probe" "tcp_health" {
  name                = "squid-probe"
  loadbalancer_id     = azurerm_lb.this.id
  protocol            = "Tcp"
  port                = 8080 # Healthcheck listener from install script
  interval_in_seconds = 5
  number_of_probes    = 2
}

resource "azurerm_lb_rule" "squid_proxy" {
  name                           = "squid-proxy-rule"
  loadbalancer_id                = azurerm_lb.this.id
  frontend_ip_configuration_name = azurerm_lb.this.frontend_ip_configuration[0].name
  protocol                       = "Tcp"
  frontend_port                  = 3128
  backend_port                   = 3128
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.this.id]
  probe_id                       = azurerm_lb_probe.tcp_health.id
  # enable_tcp_reset is deprecated
}

output "lb_id" { value = azurerm_lb.this.id }
output "backend_pool_id" { value = azurerm_lb_backend_address_pool.this.id }
output "frontend_ip_configuration_id" { value = azurerm_lb.this.frontend_ip_configuration[0].id }
output "frontend_ip_address" { value = azurerm_lb.this.frontend_ip_configuration[0].private_ip_address }
