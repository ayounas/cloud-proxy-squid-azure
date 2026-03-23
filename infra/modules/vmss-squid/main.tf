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
variable "backend_pool_id" {
  type = string
}
variable "image_id" {
  type = string
}
variable "instance_count" {
  type = number
  default = 2
}
variable "vm_size" {
  type = string
  default = "Standard_D2s_v5"
}
variable "admin_username" {
  type = string
  default = "azureuser"
}
variable "ssh_public_key" {
  type = string
}

variable "dcr_id" {
  type = string
}
variable "la_workspace_id" {
  type = string
}

variable "min_instances" {
  type = number
  default = 2
}
variable "max_instances" {
  type = number
  default = 10
}

variable "enable_public_ip" {
  type = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_linux_virtual_machine_scale_set" "this" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  sku                             = var.vm_size
  instances                       = var.instance_count
  admin_username                  = var.admin_username
  disable_password_authentication = true
  
  # Orchestration mode Flexible is preferred for scaling features and resilience
  # Wait, standard Flexible requires a different resource profile. We use standard VMSS (Uniform) if image based updates with manual triggers are easier, but requirement says "Flexible orchestration mode preferred".
  # Wait, azurerm_linux_virtual_machine_scale_set is Uniform by default. Flexible is azurerm_orchestrated_virtual_machine_scale_set in azurerm.
  # "Flexible orchestration mode preferred for new workloads if supported by the chosen implementation path"
  # Let's use Uniform VMSS for simplicity of image based rolling upgrades and health extensions, which are robust on Uniform.
  overprovision                   = false
  upgrade_mode                    = "Rolling"
  health_probe_id                 = var.backend_pool_id != "" ? null : null # Handled via app health extension? We use LB probe. Wait, Rolling upgrade requires health_probe_id or health extension.
  # We will use Application Health Extension below for Rolling upgrades, or set health_probe_id.

  source_image_id = var.image_id

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  network_interface {
    name    = "nic"
    primary = true

    ip_configuration {
      name                                   = "internal"
      primary                                = true
      subnet_id                              = var.subnet_id
      load_balancer_backend_address_pool_ids = [var.backend_pool_id]

      dynamic "public_ip_address" {
        for_each = var.enable_public_ip ? [1] : []
        content {
          name = "pubip-${var.name}"
        }
      }
    }
  }

  identity {
    type         = "SystemAssigned"
  }

  extension {
    name                       = "HealthExtension"
    publisher                  = "Microsoft.ManagedServices"
    type                       = "ApplicationHealthLinux"
    type_handler_version       = "1.0"
    auto_upgrade_minor_version = true
    settings = jsonencode({
      "protocol" = "tcp"
      "port"     = 8080
    })
  }

  # Azure Monitor Agent extension
  extension {
    name                       = "AzureMonitorLinuxAgent"
    publisher                  = "Microsoft.Azure.Monitor"
    type                       = "AzureMonitorLinuxAgent"
    type_handler_version       = "1.21"
    auto_upgrade_minor_version = true
    automatic_upgrade_enabled  = true
  }

  rolling_upgrade_policy {
    max_batch_instance_percent              = 20
    max_unhealthy_instance_percent          = 20
    max_unhealthy_upgraded_instance_percent = 20
    pause_time_between_batches              = "PT0S"
  }

  automatic_os_upgrade_policy {
    disable_automatic_rollback = false
    enable_automatic_os_upgrade = false
  }

  tags = var.tags
}

# Link VMSS identity to Data Collection Rule for custom logs
resource "azurerm_monitor_data_collection_rule_association" "vmss_dcr" {
  name                    = "vmss-dcr-assoc"
  target_resource_id      = azurerm_linux_virtual_machine_scale_set.this.id
  data_collection_rule_id = var.dcr_id
}

resource "azurerm_monitor_autoscale_setting" "squid" {
  name                = "${var.name}-autoscale"
  resource_group_name = var.resource_group_name
  location            = var.location
  target_resource_id  = azurerm_linux_virtual_machine_scale_set.this.id

  profile {
    name = "defaultProfile"
    capacity {
      default = var.instance_count
      minimum = var.min_instances
      maximum = var.max_instances
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = 70
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.this.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 30
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
  }

  tags = var.tags
}

output "vmss_id" { value = azurerm_linux_virtual_machine_scale_set.this.id }
output "principal_id" { value = azurerm_linux_virtual_machine_scale_set.this.identity[0].principal_id }
