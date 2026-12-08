# =========================================================================
# LOCAL FALLBACKS VOOR FEATURE-BRANCH VALIDATIE (GitOps Best Practice)
# =========================================================================
locals {
  # Hub / Platform Fallbacks
  hub_rg_name   = try(data.terraform_remote_state.base.outputs.hub_resource_group_name, "rg-wlcs-hub-prod-001")
  hub_vnet_name = try(data.terraform_remote_state.base.outputs.hub_vnet_name, "vnet-wlcs-hub-prod-001")
  hub_vnet_id   = "/subscriptions/${var.subscription_id_platform}/resourceGroups/${local.hub_rg_name}/providers/Microsoft.Network/virtualNetworks/${local.hub_vnet_name}"
  location      = try(data.terraform_remote_state.base.outputs.hub_location, "northeurope")

  # Dev Workload Fallbacks
  dev_rg_name     = try(data.terraform_remote_state.base.outputs.dev_resource_group_name, "rg-wlcs-logistics-dev-001")
  spoke_vnet_name = "vnet-wlcs-logistics-dev-001"
  spoke_vnet_id   = "/subscriptions/${var.subscription_id_dev}/resourceGroups/${local.dev_rg_name}/providers/Microsoft.Network/virtualNetworks/${local.spoke_vnet_name}"

  # Jumpbox regio in België (waar wel ruime VM-capaciteit beschikbaar is)
  mgmt_location = "belgiumcentral"
}

# =========================================================================
# 1. ENTERPRISE CLOUD TOEGANG VIA AZURE BASTION (IN CENTRALE HUB)
# =========================================================================

resource "azurerm_subnet" "bastion_subnet" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = local.hub_rg_name
  virtual_network_name = local.hub_vnet_name
  address_prefixes     = ["10.0.4.0/26"]
}

resource "azurerm_public_ip" "bastion_pip" {
  name                = "pip-wlcs-bastion-prod-001"
  location            = local.location
  resource_group_name = local.hub_rg_name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    Environment = "Platform"
    Project     = "WLCS-Core"
    Owner       = "sys-admins"
  }
}

resource "azurerm_bastion_host" "bastion" {
  name                = "bas-wlcs-platform-prod-001"
  location            = local.location
  resource_group_name = local.hub_rg_name
  sku                 = "Basic"

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.bastion_subnet.id
    public_ip_address_id = azurerm_public_ip.bastion_pip.id
  }

  tags = {
    Environment = "Platform"
    Project     = "WLCS-Core"
    Owner       = "sys-admins"
    Lifecycle   = "Ephemeral-On-Demand"
  }
}

# =========================================================================
# 2. MANAGEMENT SPOKE IN BELGIUM CENTRAL + CROSS-REGION PEERING & DNS
# =========================================================================

resource "azurerm_virtual_network" "mgmt_vnet" {
  provider            = azurerm.dev
  name                = "vnet-wlcs-mgmt-be-001"
  location            = local.mgmt_location
  resource_group_name = local.dev_rg_name
  address_space       = ["10.2.0.0/24"]

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

resource "azurerm_subnet" "mgmt_subnet" {
  provider             = azurerm.dev
  name                 = "snet-wlcs-mgmt-be"
  resource_group_name  = local.dev_rg_name
  virtual_network_name = azurerm_virtual_network.mgmt_vnet.name
  address_prefixes     = ["10.2.0.0/26"]
}

# Peering: Hub (Bastion) <-> Management VNet (Jumpbox in België)
resource "azurerm_virtual_network_peering" "hub_to_mgmt" {
  name                      = "peer-hub-to-mgmt-be"
  resource_group_name       = local.hub_rg_name
  virtual_network_name      = local.hub_vnet_name
  remote_virtual_network_id = azurerm_virtual_network.mgmt_vnet.id
  allow_forwarded_traffic   = true
}

resource "azurerm_virtual_network_peering" "mgmt_to_hub" {
  provider                  = azurerm.dev
  name                      = "peer-mgmt-be-to-hub"
  resource_group_name       = local.dev_rg_name
  virtual_network_name      = azurerm_virtual_network.mgmt_vnet.name
  remote_virtual_network_id = local.hub_vnet_id
  allow_forwarded_traffic   = true
}

# Peering: Management VNet (Jumpbox) <-> Dev Spoke (Private Endpoint Webportaal)
resource "azurerm_virtual_network_peering" "mgmt_to_spoke" {
  provider                  = azurerm.dev
  name                      = "peer-mgmt-be-to-spoke"
  resource_group_name       = local.dev_rg_name
  virtual_network_name      = azurerm_virtual_network.mgmt_vnet.name
  remote_virtual_network_id = local.spoke_vnet_id
  allow_forwarded_traffic   = true
}

resource "azurerm_virtual_network_peering" "spoke_to_mgmt" {
  provider                  = azurerm.dev
  name                      = "peer-spoke-to-mgmt-be"
  resource_group_name       = local.dev_rg_name
  virtual_network_name      = local.spoke_vnet_name
  remote_virtual_network_id = azurerm_virtual_network.mgmt_vnet.id
  allow_forwarded_traffic   = true
}

# Koppel de Private DNS Zone van het Webportaal aan het Management VNet
resource "azurerm_private_dns_zone_virtual_network_link" "webapp_dns_mgmt_link" {
  provider            = azurerm.dev
  name                = "link-webapp-dns-to-mgmt-be"
  private_dns_zone_id = "/subscriptions/${var.subscription_id_dev}/resourceGroups/${local.dev_rg_name}/providers/Microsoft.Network/privateDnsZones/privatelink.azurewebsites.net"
  virtual_network_id  = azurerm_virtual_network.mgmt_vnet.id

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

# =========================================================================
# 3. MANAGEMENT VIRTUELE MACHINE (JUMPBOX) IN BELGIUM CENTRAL
# =========================================================================

resource "random_password" "mgmt_vm_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "azurerm_network_interface" "mgmt_nic" {
  provider            = azurerm.dev
  name                = "nic-wlcs-mgmt-dev-001"
  location            = local.mgmt_location
  resource_group_name = local.dev_rg_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.mgmt_subnet.id
    private_ip_address_allocation = "Dynamic"
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}

resource "azurerm_windows_virtual_machine" "mgmt_vm" {
  provider            = azurerm.dev
  name                = "vm-wlcs-mgmt01"
  resource_group_name = local.dev_rg_name
  location            = local.mgmt_location
  size                = "Standard_D2s_v6" # Kies hier een van de beschikbare 2-vCPU SKUs in Belgium Central
  admin_username      = "wlcsadmin"
  admin_password      = random_password.mgmt_vm_password.result

  network_interface_ids = [
    azurerm_network_interface.mgmt_nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-Datacenter-azure-edition"
    version   = "latest"
  }

  tags = {
    Environment = "Dev"
    Project     = "WLCS-Logistics"
    Owner       = "sys-admins"
  }
}