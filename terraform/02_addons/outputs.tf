output "mgmt_vm_private_ip" {
  value       = azurerm_network_interface.mgmt_nic.private_ip_address
  description = "Het interne IP-adres van de Jumpbox VM."
}

output "mgmt_vm_admin_password" {
  value       = random_password.mgmt_vm_password.result
  sensitive   = true
  description = "Het gegenereerde wachtwoord voor wlcsadmin (op te vragen via terraform output -raw mgmt_vm_admin_password)."
}
