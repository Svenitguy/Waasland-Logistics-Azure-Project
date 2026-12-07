terraform {
  required_version = ">= 1.5.7"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-wlcs-tfstate-prod-001"
    storage_account_name = "stwlcstfstateprod001"
    container_name       = "tfstate"
    key                  = "addons/terraform.tfstate"
    use_oidc             = true
  }
}

# Standaard provider voor de Centrale Hub (Bastion, Hub RG)
provider "azurerm" {
  features {}
  use_oidc                        = true
  subscription_id                 = var.subscription_id_platform
  resource_provider_registrations = "core"
}

# Specifieke provider-alias voor de Dev Workload (waar de VM komt)
provider "azurerm" {
  alias = "dev"
  features {}
  use_oidc                        = true
  subscription_id                 = var.subscription_id_dev
  resource_provider_registrations = "core"
}

# VARIABLES
variable "subscription_id_platform" {
  type        = string
  description = "De Subscription ID voor de centrale Netwerkhub (Platform)"
}

variable "subscription_id_dev" {
  type        = string
  description = "De Subscription ID voor de Dev Workload (Logistics Dev)"
}
