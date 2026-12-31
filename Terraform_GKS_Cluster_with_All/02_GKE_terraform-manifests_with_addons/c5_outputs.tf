output "gke_cluster_name" {
  description = "GKE cluster name."
  value       = google_container_cluster.main.name
}

output "gke_cluster_location" {
  description = "GKE regional cluster location."
  value       = google_container_cluster.main.location
}

output "gke_cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = google_container_cluster.main.endpoint
  sensitive   = true
}

output "gke_workload_identity_pool" {
  description = "Workload Identity pool configured for the cluster."
  value       = google_container_cluster.main.workload_identity_config[0].workload_pool
}

output "gke_node_service_account" {
  description = "Least-privilege node service account."
  value       = google_service_account.nodes.email
}

output "to_configure_kubectl" {
  description = "Command to configure kubectl for this cluster."
  value       = "gcloud container clusters get-credentials ${google_container_cluster.main.name} --region ${google_container_cluster.main.location} --project ${var.project_id}"
}
