variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "Regional GKE cluster location."
  type        = string
  default     = "asia-south1"
}

variable "environment_name" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "business_division" {
  description = "Business unit used for cluster naming."
  type        = string
  default     = "retail"
}

variable "network_name" {
  description = "VPC created by the network stage."
  type        = string
}

variable "subnetwork_name" {
  description = "GKE node subnet created by the network stage."
  type        = string
}

variable "pods_secondary_range_name" {
  description = "Secondary range name for Pod IP allocation."
  type        = string
}

variable "services_secondary_range_name" {
  description = "Secondary range name for Service IP allocation."
  type        = string
}

variable "cluster_name" {
  description = "Base name for the GKE cluster."
  type        = string
  default     = "retail-gke"
}

variable "api_server_authorized_ip_ranges" {
  description = "Restricted public CIDRs allowed to reach the Kubernetes API endpoint."
  type        = list(string)

  validation {
    condition = length(var.api_server_authorized_ip_ranges) > 0 && alltrue([
      for cidr in var.api_server_authorized_ip_ranges :
      can(cidrhost(cidr, 0)) && cidr != "0.0.0.0/0" && cidr != "::/0"
    ])
    error_message = "Specify at least one valid, restricted CIDR; unrestricted IPv4/IPv6 ranges are not allowed."
  }
}

variable "control_plane_cidr" {
  description = "Non-overlapping /28 IPv4 range reserved for the GKE control plane."
  type        = string
  default     = "172.20.0.0/28"
}

variable "node_machine_type" {
  description = "Compute Engine machine type for GKE nodes."
  type        = string
  default     = "e2-standard-2"
}

variable "node_min_count" {
  description = "Minimum nodes per zone for the regional node pool."
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum nodes per zone for the regional node pool."
  type        = number
  default     = 3
}

variable "node_disk_size_gb" {
  description = "Boot disk size per GKE node."
  type        = number
  default     = 50
}

variable "tags" {
  description = "Labels applied to Google Cloud resources."
  type        = map(string)
  default = {
    managed_by = "terraform"
    project    = "retail-store"
  }
}
