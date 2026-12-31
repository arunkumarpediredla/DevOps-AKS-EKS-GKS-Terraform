resource "google_sql_database_instance" "catalog" {
  project             = var.project_id
  name                = "${local.prefix}-catalog-mysql"
  region              = var.region
  database_version    = "MYSQL_8_0"
  deletion_protection = false

  settings {
    tier              = var.mysql_tier
    availability_type = "ZONAL"
    disk_type         = "PD_SSD"
    disk_size         = 20
    disk_autoresize   = true
    user_labels       = local.labels

    backup_configuration {
      enabled                        = true
      binary_log_enabled             = true
      point_in_time_recovery_enabled = true
    }

    ip_configuration {
      ipv4_enabled    = false
      private_network = data.google_compute_network.main.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }
  }
}

resource "google_sql_database" "catalog" {
  project  = var.project_id
  name     = "catalog"
  instance = google_sql_database_instance.catalog.name
}

resource "google_sql_user" "catalog" {
  project  = var.project_id
  name     = var.mysql_admin_username
  instance = google_sql_database_instance.catalog.name
  password = random_password.mysql.result
}

resource "google_secret_manager_secret" "catalog_credentials" {
  project   = var.project_id
  secret_id = "${local.prefix}-catalog-db-credentials"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "catalog_credentials" {
  secret      = google_secret_manager_secret.catalog_credentials.id
  secret_data = jsonencode({ username = var.mysql_admin_username, password = random_password.mysql.result })
}

resource "google_project_iam_member" "catalog_cloudsql" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.application["catalog"].email}"
}
