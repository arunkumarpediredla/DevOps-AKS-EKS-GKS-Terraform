data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

data "azurerm_subnet" "aks" {
  name                 = var.aks_subnet_name
  virtual_network_name = var.virtual_network_name
  resource_group_name  = data.azurerm_resource_group.main.name
}

data "azurerm_public_ip" "aks_egress" {
  name                = var.egress_public_ip_name
  resource_group_name = data.azurerm_resource_group.main.name
}

locals {
  name           = "${var.business_division}-${var.environment_name}"
  aks_name       = "${local.name}-${var.cluster_name}"
  workspace_name = "${local.name}-aks-law"
}
