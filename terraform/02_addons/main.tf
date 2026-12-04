# =========================================================================
# LOCAL FALLBACKS VOOR FEATURE-BRANCH VALIDATIE (GitOps Best Practice)
# =========================================================================
locals {
  # Hub / Platform Fallbacks
  hub_rg_name   = try(data.terraform_remote_state.base.outputs.hub_resource_group_name, "rg-wlcs-hub-prod-001")
  hub_vnet_name = try(data.terraform_remote_state.base.outputs.hub_vnet_name, "vnet-wlcs-hub-prod-001")
  location      = try(data.terraform_remote_state.base.outputs.hub_location, "westeurope")

  # Dev Workload Fallbacks (NIEUW)
  dev_rg_name   = try(data.terraform_remote_state.base.outputs.dev_resource_group_name, "rg-wlcs-logistics-dev-001")
  app_subnet_id = try(data.terraform_remote_state.base.outputs.app_subnet_id, "/subscriptions/${var.subscription_id_dev}/resourceGroups/rg-wlcs-logistics-dev-001/providers/Microsoft.Network/virtualNetworks/vnet-wlcs-logistics-dev-001/subnets/snet-logistics-app-dev")
}

# =========================================================================
# 1. ENTERPRISE CLOUD TOEGANG VIA AZURE BASTION (DYNAMIC PROVISIONING)
# =========================================================================

# Het verplichte subnet voor Azure Bastion binnen het centrale Hub VNet
resource "azurerm_subnet" "bastion_subnet" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = local.hub_rg_name
  virtual_network_name = local.hub_vnet_name
  address_prefixes     = ["10.0.4.0/26"]
}

# Het publieke IP-adres ten behoeve van de Bastion service
resource "azurerm_public_ip" "bastion_pip" {
  name                = "pip-wlcs-bastion-prod-001"
  location            = local.location
  resource_group_name = local.hub_rg_name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    Environment = "Platform"
    Project     = "WLCS-Azure-Enterprise"
    Owner       = "sys-admins"
  }
}

# De Azure Bastion Host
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
    Project     = "WLCS-Azure-Enterprise"
    Owner       = "sys-admins"
    Lifecyle    = "Ephemeral-On-Demand"
  }
}

# =========================================================================
# 2. MANAGEMENT VIRTUELE MACHINE (JUMPBOX) IN DEV WORKLOAD
# =========================================================================

# Genereer een tijdelijk, veilig wachtwoord (verdwijnt mee bij terraform destroy)
resource "random_password" "mgmt_vm_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Virtuele Netwerkkaart (NIC) - GEEN Public IP conform WAF / Zero-Trust
resource "azurerm_network_interface" "mgmt_nic" {
  provider            = azurerm.dev
  name                = "nic-wlcs-mgmt-dev-001"
  location            = local.location
  resource_group_name = local.dev_rg_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = local.app_subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

# De Windows Server VM (Desktop Experience voor beheer & browser-tests)
resource "azurerm_windows_virtual_machine" "mgmt_vm" {
  provider            = azurerm.dev
  name                = "vm-wlcs-mgmt01"
  resource_group_name = local.dev_rg_name
  location            = local.location
  size                = "Standard_B2s" # 2 vCPU, 4 GB RAM (nodig voor Windows Desktop)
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
    Environment = "Development"
    Project     = "WLCS-Azure-Enterprise"
    Owner       = "sys-admins"
  }
}
