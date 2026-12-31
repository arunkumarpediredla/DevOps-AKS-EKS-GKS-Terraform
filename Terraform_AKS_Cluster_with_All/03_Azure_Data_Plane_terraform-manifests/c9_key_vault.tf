resource "azurerm_key_vault" "retailstore" {
  name                          = "retail${replace(var.environment_name, "-", "")}kv${random_string.suffix.result}"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  soft_delete_retention_days    = 7
  purge_protection_enabled      = true
  public_network_access_enabled = true

  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
    ip_rules = concat(
      var.terraform_runner_ip_cidrs,
      [data.azurerm_public_ip.aks_egress.ip_address]
    )
  }

  tags = merge(var.tags, {
    Environment = var.environment_name
    Component   = "RetailStore secrets"
  })
}

resource "azurerm_role_assignment" "terraform_key_vault_secrets" {
  scope                = azurerm_key_vault.retailstore.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_role_assignment" "aks_key_vault_secrets" {
  scope                            = azurerm_key_vault.retailstore.id
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = var.key_vault_csi_identity_object_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_key_vault_secret" "catalog_db_user" {
  name         = "catalog-db-username"
  value        = var.mysql_admin_username
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "catalog_db_password" {
  name         = "catalog-db-password"
  value        = random_password.database.result
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "orders_db_user" {
  name         = "orders-db-username"
  value        = var.postgres_admin_username
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "orders_db_password" {
  name         = "orders-db-password"
  value        = random_password.database.result
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "cart_cosmos_endpoint" {
  name         = "cart-cosmos-endpoint"
  value        = azurerm_cosmosdb_account.cart.endpoint
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "cart_cosmos_key" {
  name         = "cart-cosmos-key"
  value        = azurerm_cosmosdb_account.cart.primary_key
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "checkout_redis_url" {
  name         = "checkout-redis-url"
  value        = "rediss://:${urlencode(azurerm_redis_cache.checkout.primary_access_key)}@${azurerm_redis_cache.checkout.hostname}:6380"
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "orders_servicebus_connection" {
  name         = "orders-servicebus-connection-string"
  value        = azurerm_servicebus_queue_authorization_rule.orders_app.primary_connection_string
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}

resource "azurerm_key_vault_secret" "orders_servicebus_queue" {
  name         = "orders-servicebus-queue"
  value        = azurerm_servicebus_queue.orders.name
  key_vault_id = azurerm_key_vault.retailstore.id
  depends_on   = [azurerm_role_assignment.terraform_key_vault_secrets]
}
