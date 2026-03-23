variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "retention_in_days" {
  type = number
  default = 30
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_log_analytics_workspace" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.retention_in_days
  tags                = var.tags
}

# Create Data Collection Endpoint for AMA
resource "azurerm_monitor_data_collection_endpoint" "this" {
  name                = "${var.name}-dce"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# Custom Log Table for Squid Logs
resource "azurerm_log_analytics_workspace_table" "squid_access" {
  workspace_id = azurerm_log_analytics_workspace.this.id
  name         = "SquidAccess_CL"
  retention_in_days = var.retention_in_days
}

# Data Collection Rule for text logs
resource "azurerm_monitor_data_collection_rule" "squid_logs" {
  name                        = "${var.name}-dcr"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.this.id

  # Required streams/destinations for text logs
  stream_declaration {
    stream_name = "Custom-SquidAccess_CL"
    column {
      name = "TimeGenerated"
      type = "datetime"
    }
    column {
      name = "RawData"
      type = "string"
    }
  }

  data_sources {
    log_file {
      name          = "SquidLogs"
      format        = "text"
      streams       = ["Custom-SquidAccess_CL"]
      file_patterns = ["/var/log/squid/access.json"]
      settings {
        text {
          record_start_timestamp_format = "ISO 8601"
        }
      }
    }
  }

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.this.id
      name                  = "law-dest"
    }
  }

  data_flow {
    streams      = ["Custom-SquidAccess_CL"]
    destinations = ["law-dest"]
    transform_kql = "source | extend TimeGenerated = now()"
  }

  tags = var.tags
}

output "workspace_id" { value = azurerm_log_analytics_workspace.this.id }
output "workspace_customer_id" { value = azurerm_log_analytics_workspace.this.workspace_id }
output "dcr_id" { value = azurerm_monitor_data_collection_rule.squid_logs.id }
