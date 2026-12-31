output "project_id" {
  value = var.project_id
}

output "catalog_mysql_private_ip" {
  value = google_sql_database_instance.catalog.private_ip_address
}

output "catalog_mysql_database" {
  value = google_sql_database.catalog.name
}

output "catalog_mysql_secret_id" {
  value = google_secret_manager_secret.catalog_credentials.secret_id
}

output "cart_firestore_database" {
  value = google_firestore_database.cart.name
}

output "checkout_redis_host" {
  value = google_redis_instance.checkout.host
}

output "checkout_redis_port" {
  value = google_redis_instance.checkout.port
}

output "orders_postgresql_private_ip" {
  value = google_sql_database_instance.orders.private_ip_address
}

output "orders_postgresql_database" {
  value = google_sql_database.orders.name
}

output "orders_postgresql_secret_id" {
  value = google_secret_manager_secret.orders_credentials.secret_id
}

output "orders_pubsub_topic" {
  value = google_pubsub_topic.orders.name
}

output "orders_pubsub_subscription" {
  value = google_pubsub_subscription.orders.name
}

output "workload_service_accounts" {
  value = { for name, account in google_service_account.application : name => account.email }
}

output "catalog_service_account_email" {
  value = google_service_account.application["catalog"].email
}

output "carts_service_account_email" {
  value = google_service_account.application["carts"].email
}

output "checkout_service_account_email" {
  value = google_service_account.application["checkout"].email
}

output "orders_service_account_email" {
  value = google_service_account.application["orders"].email
}

output "ui_service_account_email" {
  value = google_service_account.application["ui"].email
}
