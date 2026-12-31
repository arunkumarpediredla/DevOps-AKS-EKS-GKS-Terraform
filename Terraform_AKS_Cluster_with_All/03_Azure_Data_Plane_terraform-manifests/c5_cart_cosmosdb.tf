resource "azurerm_cosmosdb_account" "cart" {
  name                = "${replace(local.name, "-", "")}cart${random_string.suffix.result}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  offer_type          = "Standard"
  kind                = "GlobalDocumentDB"

  automatic_failover_enabled        = false
  public_network_access_enabled     = true
  local_authentication_enabled      = true
  is_virtual_network_filter_enabled = false
  ip_range_filter = [
    "${data.azurerm_public_ip.aks_egress.ip_address}/32"
  ]

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = data.azurerm_resource_group.main.location
    failover_priority = 0
  }

  capabilities {
    name = "EnableServerless"
  }

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "Cart"
  })
}

resource "azurerm_cosmosdb_sql_database" "cart" {
  name                = "carts"
  resource_group_name = data.azurerm_resource_group.main.name
  account_name        = azurerm_cosmosdb_account.cart.name
}

resource "azurerm_cosmosdb_sql_container" "cart_items" {
  name                  = "Items"
  resource_group_name   = data.azurerm_resource_group.main.name
  account_name          = azurerm_cosmosdb_account.cart.name
  database_name         = azurerm_cosmosdb_sql_database.cart.name
  partition_key_paths   = [var.cosmos_container_partition_key]
  partition_key_version = 1
}
