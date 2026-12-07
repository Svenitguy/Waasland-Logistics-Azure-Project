resource "random_string" "kv_unique" {
  length  = 4
  special = false
  upper   = false
}

resource "azurerm_key_vault" "kv" {
  provider                   = azurerm.dev
  name                       = "kv-wlcs-log-dev-${random_string.kv_unique.result}"
  location                   = var.location
  resource_group_name        = var.dev_resource_group_name
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false # Ideaal voor DEV zodat Terraform hem MAG purgen!
  rbac_authorization_enabled = true

  public_network_access_enabled = false

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

# De Private DNS Zone (Fysiek beheerd door Terraform in deze module)
resource "azurerm_private_dns_zone" "kv_dns" {
  provider            = azurerm.dev
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = var.dev_resource_group_name

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "kv_dns_link" {
  provider            = azurerm.dev
  name                = "link-kv-dns-to-spoke"
  private_dns_zone_id = azurerm_private_dns_zone.kv_dns.id
  virtual_network_id  = var.spoke_vnet_id

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

# Private Endpoint in het Applicatiesubnet
resource "azurerm_private_endpoint" "kv_pe" {
  provider            = azurerm.dev
  name                = "pe-kv-wlcs-log-dev-001"
  location            = var.location
  resource_group_name = var.dev_resource_group_name
  subnet_id           = var.app_subnet_id

  private_service_connection {
    name                           = "psc-kv-wlcs"
    private_connection_resource_id = azurerm_key_vault.kv.id
    is_manual_connection           = false
    subresource_names              = ["vault"]
  }

  private_dns_zone_group {
    name                 = "dns-group-kv"
    private_dns_zone_ids = [azurerm_private_dns_zone.kv_dns.id]
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}
