# =========================================================================
# 1. CORE NETWERKINFRASTRUCTUUR (HUB-SPOKE TOPOLOGIE via module)
# =========================================================================
module "network" {
  source = "./modules/network"

  providers = {
    azurerm.hub = azurerm
    azurerm.dev = azurerm.dev
  }

  location                 = var.location
  subscription_id_platform = var.subscription_id_platform
  subscription_id_dev      = var.subscription_id_dev
}

# =========================================================================
# 1B. SECURITY LAYER (Azure Key Vault via eigen module)
# =========================================================================
module "keyvault" {
  source = "./modules/keyvault"

  providers = {
    azurerm.dev = azurerm.dev
  }

  location                = var.location
  dev_resource_group_name = module.network.dev_resource_group_name
  spoke_vnet_id           = module.network.spoke_vnet_id
  app_subnet_id           = module.network.app_subnet_id
  tenant_id               = var.tenant_id
}

# =========================================================================
# 2. COMPUTE, STORAGE & BEDRIJFSAPPLICATIE (STORAGE via module)
# =========================================================================
module "storage" {
  source = "./modules/storage"

  providers = {
    azurerm.dev = azurerm.dev
  }

  location                = var.location
  dev_resource_group_name = module.network.dev_resource_group_name
  spoke_vnet_id           = module.network.spoke_vnet_id
  app_subnet_id           = module.network.app_subnet_id
}

# =========================================================================
# 3. SECURITY & DATA LAYER (Azure Key Vault & Serverless SQL Database)
# =========================================================================
module "database" {
  source = "./modules/database"

  # GECORRIGEERD: De AzAPI provider is nu expliciet doorgelust naar de child module
  providers = {
    azurerm     = azurerm     # De standaard provider (Platform/OIDC Hub context)
    azurerm.dev = azurerm.dev # De specifieke Dev workload provider
    azapi       = azapi       # Koppelt de geavanceerde Microsoft REST-API provider door
  }

  # CAF & POLICY RESILIENCE FIX: Database wijkt uit naar België omdat Ierland/Amsterdam vol zitten
  location                = "belgiumcentral"
  dev_resource_group_name = module.network.dev_resource_group_name
  tenant_id               = var.tenant_id

  spoke_vnet_id = module.network.spoke_vnet_id
  app_subnet_id = module.network.app_subnet_id
  db_subnet_id  = module.network.db_subnet_id
}

# =========================================================================
# FASE 4: LOGISTIEK WEBPORTAAL (AZURE APP SERVICE MET PRIVATE ENDPOINT)
# =========================================================================
module "webapp" {
  source = "./modules/webapp"

  providers = {
    azurerm.dev = azurerm.dev
  }

  location                = var.location
  dev_resource_group_name = module.network.dev_resource_group_name
  web_subnet_id           = module.network.web_subnet_id
  app_subnet_id           = module.network.app_subnet_id
  spoke_vnet_id           = module.network.spoke_vnet_id
  sql_server_fqdn         = module.database.sql_server_fqdn
  sql_database_name       = module.database.sql_database_name

}

# =========================================================================
# FASE 5: CENTRALE MONITORING, SECURITY LOGGING & FINOPS BUDGET (WAF)
# =========================================================================
module "monitoring" {
  source = "./modules/monitoring"

  providers = {
    azurerm.hub = azurerm
    azurerm.dev = azurerm.dev
  }

  location                = var.location
  hub_resource_group_name = module.network.hub_rg_name
  subscription_id_dev     = var.subscription_id_dev
  key_vault_id            = module.keyvault.key_vault_id
  web_app_id              = module.webapp.web_app_id
  alert_email             = "sven.velleman@svenitguy.be"
}
