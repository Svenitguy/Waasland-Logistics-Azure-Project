resource "random_string" "webapp_unique" {
  length  = 5
  special = false
  upper   = false
}

# 1. App Service Plan (Linux B1 in West Europe waar wel B1-quotum is: 0 of 30)
resource "azurerm_service_plan" "wlcs_plan" {
  provider            = azurerm.dev
  name                = "asp-wlcs-logistics-dev-001"
  resource_group_name = var.dev_resource_group_name
  location            = "belgiumcentral"
  os_type             = "Linux"
  sku_name            = "B1"

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

# 2. Het Logistieke Webportaal (Zero-Trust: publieke toegang uit + Cross-Region Private Endpoint)
resource "azurerm_linux_web_app" "wlcs_portal" {
  provider                      = azurerm.dev
  name                          = "app-wlcs-portaal-dev-${random_string.webapp_unique.result}"
  resource_group_name           = var.dev_resource_group_name
  location                      = "belgiumcentral"
  service_plan_id               = azurerm_service_plan.wlcs_plan.id
  https_only                    = true
  public_network_access_enabled = false

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on           = false
    minimum_tls_version = "1.2"
    application_stack {
      python_version = "3.11"
    }
  }

  app_settings = {
    "APP_ENVIRONMENT"   = "WLCS-Logistics-Production-Sim"
    "SQL_SERVER_FQDN"   = var.sql_server_fqdn
    "SQL_DATABASE_NAME" = var.sql_database_name
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

# 3. Private DNS Zone & Private Endpoint in North Europe (bij het Spoke VNet)
resource "azurerm_private_dns_zone" "webapp_dns" {
  provider            = azurerm.dev
  name                = "privatelink.azurewebsites.net"
  resource_group_name = var.dev_resource_group_name

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "webapp_dns_link" {
  provider            = azurerm.dev
  name                = "link-webapp-dns-to-spoke"
  private_dns_zone_id = azurerm_private_dns_zone.webapp_dns.id
  virtual_network_id  = var.spoke_vnet_id

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

resource "azurerm_private_endpoint" "webapp_pe" {
  provider            = azurerm.dev
  name                = "pe-app-wlcs-portaal-dev-001"
  location            = var.location
  resource_group_name = var.dev_resource_group_name
  subnet_id           = var.app_subnet_id

  private_service_connection {
    name                           = "psc-app-wlcs-portaal"
    private_connection_resource_id = azurerm_linux_web_app.wlcs_portal.id
    is_manual_connection           = false
    subresource_names              = ["sites"]
  }

  private_dns_zone_group {
    name                 = "dns-group-webapp"
    private_dns_zone_ids = [azurerm_private_dns_zone.webapp_dns.id]
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}
