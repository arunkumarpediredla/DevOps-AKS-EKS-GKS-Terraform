resource "azurerm_postgresql_flexible_server" "orders" {
  name                          = "${local.name}-orders-postgres-${random_string.suffix.result}"
  resource_group_name           = data.azurerm_resource_group.main.name
  location                      = data.azurerm_resource_group.main.location
  version                       = "16"
  administrator_login           = var.postgres_admin_username
  administrator_password        = random_password.database.result
  sku_name                      = "B_Standard_B1ms"
  storage_mb                    = 32768
  backup_retention_days         = 7
  public_network_access_enabled = true

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "Orders"
  })
}

resource "azurerm_postgresql_flexible_server_database" "orders" {
  name      = "ordersdb"
  server_id = azurerm_postgresql_flexible_server.orders.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "aks" {
  name             = "aks-static-egress"
  server_id        = azurerm_postgresql_flexible_server.orders.id
  start_ip_address = data.azurerm_public_ip.aks_egress.ip_address
  end_ip_address   = data.azurerm_public_ip.aks_egress.ip_address
}
