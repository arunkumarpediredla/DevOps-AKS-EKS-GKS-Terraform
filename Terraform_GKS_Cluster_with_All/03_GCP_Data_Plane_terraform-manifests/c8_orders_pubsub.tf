resource "google_pubsub_topic" "orders" {
  project = var.project_id
  name    = "${local.prefix}-orders"
  labels  = local.labels
}

resource "google_pubsub_subscription" "orders" {
  project                    = var.project_id
  name                       = "${local.prefix}-orders-worker"
  topic                      = google_pubsub_topic.orders.id
  ack_deadline_seconds       = 30
  message_retention_duration = "604800s"
}

resource "google_pubsub_topic_iam_member" "orders_publisher" {
  project = var.project_id
  topic   = google_pubsub_topic.orders.name
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:${google_service_account.application["orders"].email}"
}

resource "google_pubsub_subscription_iam_member" "orders_subscriber" {
  project      = var.project_id
  subscription = google_pubsub_subscription.orders.name
  role         = "roles/pubsub.subscriber"
  member       = "serviceAccount:${google_service_account.application["orders"].email}"
}
