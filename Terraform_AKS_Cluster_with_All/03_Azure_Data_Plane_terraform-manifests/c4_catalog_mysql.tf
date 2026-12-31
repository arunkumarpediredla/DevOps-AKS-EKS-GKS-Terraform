resource "azurerm_mysql_flexible_server" "catalog" {
  name                   = "${local.name}-catalog-mysql-${random_string.suffix.result}"
  resource_group_name    = data.azurerm_resource_group.main.name
  location               = data.azurerm_resource_group.main.location
  administrator_login    = var.mysql_admin_username
  administrator_password = random_password.database.result
  version                = "8.0.21"
  sku_name               = "B_Standard_B1ms"
  backup_retention_days  = 7
  public_network_access  = "Enabled"
  storage {
    size_gb = 20
  }

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "Catalog"
  })
}

resource "azurerm_mysql_flexible_database" "catalog" {
  name                = "catalogdb"
  resource_group_name = data.azurerm_resource_group.main.name
  server_name         = azurerm_mysql_flexible_server.catalog.name
  charset             = "utf8mb4"
  collation           = "utf8mb4_unicode_ci"
}

resource "azurerm_mysql_flexible_server_firewall_rule" "aks" {
  name                = "aks-static-egress"
  resource_group_name = data.azurerm_resource_group.main.name
  server_name         = azurerm_mysql_flexible_server.catalog.name
  start_ip_address    = data.azurerm_public_ip.aks_egress.ip_address
  end_ip_address      = data.azurerm_public_ip.aks_egress.ip_address
}
