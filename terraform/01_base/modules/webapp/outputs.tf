output "web_app_id" {
  value       = azurerm_linux_web_app.wlcs_portal.id
  description = "Het resource ID van het logistieke webportaal."
}

output "web_app_default_hostname" {
  value       = azurerm_linux_web_app.wlcs_portal.default_hostname
  description = "De hostnaam van het webportaal."
}
