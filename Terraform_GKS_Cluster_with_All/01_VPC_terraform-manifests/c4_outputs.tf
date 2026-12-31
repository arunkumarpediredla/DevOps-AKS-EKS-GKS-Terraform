output "project_id" {
  description = "Google Cloud project hosting the GKE stack."
  value       = var.project_id
}

output "region" {
  description = "Region used by this stack."
  value       = var.region
}

output "network_name" {
  description = "Shared VPC network name."
  value       = google_compute_network.main.name
}

output "network_id" {
  description = "Shared VPC network self-link."
  value       = google_compute_network.main.id
}

output "subnetwork_name" {
  description = "GKE node subnet name."
  value       = google_compute_subnetwork.gke.name
}

output "subnetwork_id" {
  description = "GKE node subnet self-link."
  value       = google_compute_subnetwork.gke.id
}

output "pods_secondary_range_name" {
  value = "${var.environment_name}-gke-pods"
}

output "services_secondary_range_name" {
  value = "${var.environment_name}-gke-services"
}

output "nat_ip_address" {
  description = "Stable outbound IPv4 address for private GKE nodes."
  value       = google_compute_address.nat.address
}
