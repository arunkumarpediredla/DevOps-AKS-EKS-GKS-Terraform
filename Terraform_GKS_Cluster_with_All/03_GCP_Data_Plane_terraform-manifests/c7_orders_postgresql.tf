resource "google_sql_database_instance" "orders" {
  project             = var.project_id
  name                = "${local.prefix}-orders-postgres"
  region              = var.region
  database_version    = "POSTGRES_15"
  deletion_protection = false

  settings {
    tier              = var.postgres_tier
    availability_type = "ZONAL"
    disk_type         = "PD_SSD"
    disk_size         = 20
    disk_autoresize   = true
    user_labels       = local.labels

    backup_configuration {
      enabled                        = true
      point_in_time_recovery_enabled = true
    }

    ip_configuration {
      ipv4_enabled    = false
      private_network = data.google_compute_network.main.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }
  }
}

resource "google_sql_database" "orders" {
  project  = var.project_id
  name     = "orders"
  instance = google_sql_database_instance.orders.name
}

resource "google_sql_user" "orders" {
  project  = var.project_id
  name     = var.postgres_admin_username
  instance = google_sql_database_instance.orders.name
  password = random_password.postgres.result
}

resource "google_secret_manager_secret" "orders_credentials" {
  project   = var.project_id
  secret_id = "${local.prefix}-orders-db-credentials"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "orders_credentials" {
  secret      = google_secret_manager_secret.orders_credentials.id
  secret_data = jsonencode({ username = var.postgres_admin_username, password = random_password.postgres.result })
}

resource "google_project_iam_member" "orders_cloudsql" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.application["orders"].email}"
}
