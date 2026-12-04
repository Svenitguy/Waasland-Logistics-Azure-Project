# 1. CENTRALE LOG ANALYTICS WORKSPACE (Platform Hub - WAF Operational Excellence)
resource "azurerm_log_analytics_workspace" "central_law" {
  provider            = azurerm.hub
  name                = "log-wlcs-platform-prod-001"
  location            = var.location
  resource_group_name = var.hub_resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = {
    Environment = "Platform"
    Project     = "WLCS-Core"
    Owner       = "sys-admins"
  }
}

# 2. DIAGNOSTIC SETTING: KEY VAULT AUDIT LOGS (WAF Security)
resource "azurerm_monitor_diagnostic_setting" "kv_diag" {
  provider                   = azurerm.dev
  name                       = "diag-kv-to-central-law"
  target_resource_id         = var.key_vault_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.central_law.id

  enabled_log {
    category = "AuditEvent"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# 3. DIAGNOSTIC SETTING: WEBPORTAAL LOGS & METRICS
resource "azurerm_monitor_diagnostic_setting" "webapp_diag" {
  provider                   = azurerm.dev
  name                       = "diag-webapp-to-central-law"
  target_resource_id         = var.web_app_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.central_law.id

  enabled_log {
    category = "AppServiceHTTPLogs"
  }

  enabled_log {
    category = "AppServiceConsoleLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# 4. FINOPS KOSTENBEWAKING: AUTOMATISCHE BUDGET ALERT OP DEV SUBSCRIPTION
resource "azurerm_consumption_budget_subscription" "dev_budget" {
  provider        = azurerm.dev
  name            = "budget-wlcs-logistics-dev-monthly"
  subscription_id = "/subscriptions/${var.subscription_id_dev}"

  amount     = 25
  time_grain = "Monthly"

  time_period {
    start_date = "2026-12-01T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 80.0
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = [
      var.alert_email,
    ]
  }
}
