resource "azurerm_servicebus_namespace" "orders" {
  name                = "${local.name}-orders-sb-${random_string.suffix.result}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "Standard"
  minimum_tls_version = "1.2"
  local_auth_enabled  = true

  network_rule_set {
    default_action                = "Deny"
    public_network_access_enabled = true
    trusted_services_allowed      = true
    ip_rules = [
      "${data.azurerm_public_ip.aks_egress.ip_address}/32"
    ]
  }

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "Orders"
  })
}

resource "azurerm_servicebus_queue" "orders" {
  name                                 = "${local.name}-orders-queue"
  namespace_id                         = azurerm_servicebus_namespace.orders.id
  lock_duration                        = "PT1M"
  max_delivery_count                   = 10
  default_message_ttl                  = "P1D"
  dead_lettering_on_message_expiration = true
  requires_duplicate_detection         = false
}

resource "azurerm_servicebus_queue_authorization_rule" "orders_app" {
  name     = "orders-app-send-listen"
  queue_id = azurerm_servicebus_queue.orders.id
  listen   = true
  send     = true
  manage   = false
}
