variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "workspace_id" {
  type = string
}
variable "vmss_id" {
  type = string
}
variable "action_group_email" {
  type = string
  default = "admin@internal.local"
}
variable "tags" {
  type    = map(string)
  default = {}
}

resource "azurerm_monitor_action_group" "main" {
  name                = "squid-alerts"
  resource_group_name = var.resource_group_name
  short_name          = "squidops"

  email_receiver {
    name                    = "send-to-admin"
    email_address           = var.action_group_email
    use_common_alert_schema = true
  }
}

resource "azurerm_monitor_metric_alert" "vmss_cpu" {
  name                = "High-CPU-Squid-VMSS"
  resource_group_name = var.resource_group_name
  scopes              = [var.vmss_id]
  description         = "Action will be triggered when CPU exceeds threshold"

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachineScaleSets"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 85
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}

# Example Log Analytics alert for Denied Traffic spikes
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "denied_traffic" {
  name                = "High-Denied-Traffic-Spike"
  resource_group_name = var.resource_group_name
  location            = var.location
  scopes              = [var.workspace_id]
  description         = "Alert when there are too many denied requests"
  severity            = 3
  evaluation_frequency = "PT5M"
  window_duration      = "PT5M"

  criteria {
    query                   = <<-KQL
      SquidAccess_CL
      | extend JsonData = parse_json(RawData)
      | where tostring(JsonData.status) startswith "TCP_DENIED"
    KQL
    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 100
    failing_periods {
      minimum_failing_periods_to_trigger_alert  = 1
      number_of_evaluation_periods              = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }
}
