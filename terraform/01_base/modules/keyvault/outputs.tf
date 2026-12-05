output "key_vault_id" {
  value       = azurerm_key_vault.kv.id
  description = "Het ID van de Key Vault om later door te lussen naar de database."
}

output "key_vault_name" {
  value       = azurerm_key_vault.kv.name
  description = "De unieke gegenereerde naam van de Key Vault."
}
