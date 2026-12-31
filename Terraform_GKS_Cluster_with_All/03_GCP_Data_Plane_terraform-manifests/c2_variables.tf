variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "Region for regional services."
  type        = string
  default     = "asia-south1"
}

variable "environment_name" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "business_division" {
  description = "Business unit used in resource names."
  type        = string
  default     = "retail"
}

variable "network_name" {
  description = "VPC created by the network stage."
  type        = string
}

variable "mysql_tier" {
  description = "Cloud SQL MySQL machine tier."
  type        = string
  default     = "db-f1-micro"
}

variable "postgres_tier" {
  description = "Cloud SQL PostgreSQL machine tier."
  type        = string
  default     = "db-f1-micro"
}

variable "mysql_admin_username" {
  description = "Catalog MySQL application username."
  type        = string
  default     = "retail_admin"
}

variable "postgres_admin_username" {
  description = "Orders PostgreSQL application username."
  type        = string
  default     = "retail_admin"
}

variable "tags" {
  description = "Labels applied to Google Cloud resources."
  type        = map(string)
  default = {
    managed_by = "terraform"
    project    = "retail-store"
  }
}
