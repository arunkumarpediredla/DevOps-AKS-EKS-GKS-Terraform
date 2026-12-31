data "google_compute_network" "main" {
  project = var.project_id
  name    = var.network_name
}

locals {
  prefix = "${var.business_division}-${var.environment_name}"
  labels = merge(var.tags, { environment = var.environment_name })
}

resource "random_password" "mysql" {
  length  = 32
  special = false
}

resource "random_password" "postgres" {
  length  = 32
  special = false
}

resource "google_service_account" "application" {
  for_each = toset(["catalog", "carts", "checkout", "orders", "ui"])

  project      = var.project_id
  account_id   = "${var.environment_name}-${each.value}"
  display_name = "RetailStore ${each.value} workload identity"
}
