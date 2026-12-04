variable "location" {
  type        = string
  description = "De Azure-regio voor het webportaal."
}

variable "dev_resource_group_name" {
  type        = string
  description = "De Dev Resource Group naam."
}

variable "web_subnet_id" {
  type        = string
  description = "Het ID van het gedelegeerde Web Subnet voor VNet Integration."
}

variable "app_subnet_id" {
  type        = string
  description = "Het ID van het App Subnet voor het Private Endpoint van de Web App."
}

variable "spoke_vnet_id" {
  type        = string
  description = "Het ID van het Dev Spoke VNet voor de Private DNS koppeling."
}
