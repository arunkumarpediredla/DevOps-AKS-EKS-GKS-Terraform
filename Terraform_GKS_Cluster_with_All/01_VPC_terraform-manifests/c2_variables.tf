variable "project_id" {
  description = "Google Cloud project ID with billing enabled."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the regional GKE cluster and data-plane services."
  type        = string
  default     = "asia-south1"
}

variable "environment_name" {
  description = "Environment name used in resource names."
  type        = string
  default     = "dev"
}

variable "business_division" {
  description = "Business unit used in resource names."
  type        = string
  default     = "retail"
}

variable "network_name" {
  description = "VPC network name shared by all stages."
  type        = string
  default     = "retail-dev-gke-vpc"
}

variable "node_subnet_cidr" {
  description = "Primary IPv4 range for GKE nodes."
  type        = string
  default     = "10.30.0.0/20"
}

variable "pods_secondary_cidr" {
  description = "Secondary subnet range for VPC-native GKE Pods."
  type        = string
  default     = "10.31.0.0/16"
}

variable "services_secondary_cidr" {
  description = "Secondary subnet range for GKE Services."
  type        = string
  default     = "10.32.0.0/20"
}

variable "tags" {
  description = "Labels applied to Google Cloud resources."
  type        = map(string)
  default = {
    managed_by = "terraform"
    project    = "retail-store"
  }
}
