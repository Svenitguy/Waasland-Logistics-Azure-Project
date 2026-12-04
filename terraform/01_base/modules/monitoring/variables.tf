variable "location" {
  type        = string
  description = "De Azure-regio voor de centrale Log Analytics Workspace."
}

variable "hub_resource_group_name" {
  type        = string
  description = "De centrale Platform Hub Resource Group."
}

variable "subscription_id_dev" {
  type        = string
  description = "De Subscription ID van de Dev omgeving voor het FinOps budget."
}

variable "key_vault_id" {
  type        = string
  description = "Het ID van de Key Vault voor audit-logging."
}

variable "web_app_id" {
  type        = string
  description = "Het ID van de Web App voor applicatie- en HTTP-logging."
}

variable "alert_email" {
  type        = string
  description = "E-mailadres voor FinOps budgetwaarschuwingen."
}
