data "google_compute_network" "main" {
  project = var.project_id
  name    = var.network_name
}

data "google_compute_subnetwork" "gke" {
  project = var.project_id
  region  = var.region
  name    = var.subnetwork_name
}

locals {
  gke_name = "${var.business_division}-${var.environment_name}-${var.cluster_name}"
  labels   = merge(var.tags, { environment = var.environment_name })
}

resource "google_service_account" "nodes" {
  project      = var.project_id
  account_id   = "${var.environment_name}-gke-nodes"
  display_name = "GKE node service account for ${var.environment_name}"
}

resource "google_project_iam_member" "node_service_agent" {
  project = var.project_id
  role    = "roles/container.defaultNodeServiceAccount"
  member  = "serviceAccount:${google_service_account.nodes.email}"
}

resource "google_project_iam_member" "artifact_reader" {
  project = var.project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${google_service_account.nodes.email}"
}
