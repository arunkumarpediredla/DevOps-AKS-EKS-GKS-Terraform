data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

data "azurerm_public_ip" "aks_egress" {
  name                = var.egress_public_ip_name
  resource_group_name = data.azurerm_resource_group.main.name
}

locals {
  name = "${var.business_division}-${var.environment_name}"
}

resource "random_string" "suffix" {
  length  = 6
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "random_password" "database" {
  length  = 32
  special = false
}
