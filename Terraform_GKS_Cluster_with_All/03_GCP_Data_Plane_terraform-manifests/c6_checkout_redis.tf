resource "google_redis_instance" "checkout" {
  project                 = var.project_id
  name                    = "${local.prefix}-checkout-redis"
  region                  = var.region
  tier                    = "BASIC"
  memory_size_gb          = 1
  redis_version           = "REDIS_7_0"
  authorized_network      = data.google_compute_network.main.id
  connect_mode            = "PRIVATE_SERVICE_ACCESS"
  transit_encryption_mode = "DISABLED"
  display_name            = "RetailStore checkout cache"
  labels                  = local.labels
}
