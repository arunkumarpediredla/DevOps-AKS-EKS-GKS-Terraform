resource "azurerm_redis_cache" "checkout" {
  name                          = "${local.name}-checkout-redis-${random_string.suffix.result}"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
  capacity                      = 0
  family                        = "C"
  sku_name                      = "Standard"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = true
  non_ssl_port_enabled          = false

  redis_configuration {
    maxmemory_policy = "allkeys-lru"
  }

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "Checkout"
  })
}

resource "azurerm_redis_firewall_rule" "aks" {
  name                = "aks_static_egress"
  redis_cache_name    = azurerm_redis_cache.checkout.name
  resource_group_name = data.azurerm_resource_group.main.name
  start_ip            = data.azurerm_public_ip.aks_egress.ip_address
  end_ip              = data.azurerm_public_ip.aks_egress.ip_address
}
