output "sql_server_fqdn" {
  value       = azurerm_mssql_server.sql_server.fully_qualified_domain_name
  description = "De FQDN van de Serverless SQL Server."
}

output "sql_database_name" {
  value       = azapi_resource.kmo_db.name
  description = "De naam van de logistieke SQL-database."
}
