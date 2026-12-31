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

variable "resource_group_name" {
  description = "Existing resource group created by the VNet stage."
  type        = string
  default     = "retail-dev-aks-rg"
}

variable "virtual_network_name" {
  description = "Existing VNet created by the VNet stage."
  type        = string
  default     = "retail-dev-aks-vnet"
}

variable "aks_subnet_name" {
  description = "Existing AKS node subnet created by the VNet stage."
  type        = string
  default     = "aks-nodes"
}

variable "egress_public_ip_name" {
  description = "Static public IP created by the VNet stage for stable AKS egress."
  type        = string
  default     = "retail-dev-aks-egress-pip"
}

variable "cluster_name" {
  description = "Base name of the AKS cluster."
  type        = string
  default     = "aksdemo"
}

variable "kubernetes_version" {
  description = "Kubernetes version; null selects the current region default."
  type        = string
  default     = null
}

variable "api_server_authorized_ip_ranges" {
  description = "Public CIDR ranges allowed to access the Kubernetes API. Required; do not use 0.0.0.0/0."
  type        = list(string)

  validation {
    condition = length(var.api_server_authorized_ip_ranges) > 0 && alltrue([
      for range in var.api_server_authorized_ip_ranges :
      can(cidrhost(range, 0)) && range != "0.0.0.0/0" && range != "::/0"
    ])
    error_message = "Provide at least one valid, restricted CIDR range; unrestricted IPv4/IPv6 ranges are not allowed."
  }
}

variable "pod_cidr" {
  description = "Non-overlapping pod address space for Azure CNI Overlay."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be a valid IPv4 CIDR block."
  }
}

variable "service_cidr" {
  description = "Non-overlapping Kubernetes service address space."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be a valid IPv4 CIDR block."
  }
}

variable "dns_service_ip" {
  description = "DNS service address inside service_cidr."
  type        = string
  default     = "10.0.0.10"
}

variable "system_node_vm_size" {
  description = "VM size for the AKS system node pool."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "system_node_count" {
  description = "Initial and minimum system node count. Two or more nodes are recommended for production."
  type        = number
  default     = 2

  validation {
    condition     = var.system_node_count >= 1 && var.system_node_count <= 1000
    error_message = "system_node_count must be between 1 and 1000."
  }
}

variable "user_node_vm_size" {
  description = "VM size for the AKS user node pool."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "user_node_min_count" {
  description = "Minimum number of user pool nodes."
  type        = number
  default     = 1

  validation {
    condition     = var.user_node_min_count >= 1 && var.user_node_min_count <= 1000
    error_message = "user_node_min_count must be between 1 and 1000."
  }
}

variable "user_node_max_count" {
  description = "Maximum number of user pool nodes."
  type        = number
  default     = 3

  validation {
    condition     = var.user_node_max_count >= var.user_node_min_count && var.user_node_max_count <= 1000
    error_message = "user_node_max_count must be greater than or equal to user_node_min_count and no greater than 1000."
  }
}

variable "availability_zones" {
  description = "Availability zones for node pools. Use an empty list if the selected region/SKU does not support zones."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "tags" {
  description = "Tags applied to Azure resources."
  type        = map(string)
  default = {
    Terraform = "true"
    Project   = "retail-store"
  }
}
