output "catalog_mysql_fqdn" {
  description = "Private-independent MySQL endpoint; access is limited to the AKS egress IP."
  value       = azurerm_mysql_flexible_server.catalog.fqdn
}

output "catalog_mysql_database" {
  value = azurerm_mysql_flexible_database.catalog.name
}

output "cart_cosmos_endpoint" {
  value = azurerm_cosmosdb_account.cart.endpoint
}

output "cart_cosmos_database" {
  value = azurerm_cosmosdb_sql_database.cart.name
}

output "cart_cosmos_container" {
  value = azurerm_cosmosdb_sql_container.cart_items.name
}

output "checkout_redis_hostname" {
  value = azurerm_redis_cache.checkout.hostname
}

output "orders_postgresql_fqdn" {
  value = azurerm_postgresql_flexible_server.orders.fqdn
}

output "orders_postgresql_database" {
  value = azurerm_postgresql_flexible_server_database.orders.name
}

output "orders_servicebus_namespace" {
  value = azurerm_servicebus_namespace.orders.name
}

output "orders_servicebus_queue" {
  value = azurerm_servicebus_queue.orders.name
}

output "key_vault_name" {
  value = azurerm_key_vault.retailstore.name
}

output "key_vault_id" {
  value = azurerm_key_vault.retailstore.id
}

output "aks_egress_public_ip" {
  value = data.azurerm_public_ip.aks_egress.ip_address
}
