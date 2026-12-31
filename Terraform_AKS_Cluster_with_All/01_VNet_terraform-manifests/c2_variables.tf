variable "location" {
  description = "Azure region for the virtual network resources."
  type        = string
  default     = "Central India"
}

variable "environment_name" {
  description = "Environment name used in Azure resource names."
  type        = string
  default     = "dev"
}

variable "business_division" {
  description = "Business unit used in Azure resource names."
  type        = string
  default     = "retail"
}

variable "resource_group_name" {
  description = "Name of the resource group shared by the network and AKS stages."
  type        = string
  default     = "retail-dev-aks-rg"
}

variable "virtual_network_name" {
  description = "Name of the virtual network used by AKS."
  type        = string
  default     = "retail-dev-aks-vnet"
}

variable "virtual_network_address_space" {
  description = "Address space reserved for the AKS virtual network."
  type        = list(string)
  default     = ["10.20.0.0/16"]
}

variable "aks_subnet_name" {
  description = "Subnet for AKS nodes. Azure CNI Overlay uses a separate pod CIDR."
  type        = string
  default     = "aks-nodes"
}

variable "aks_subnet_address_prefixes" {
  description = "Address prefixes for the AKS node subnet."
  type        = list(string)
  default     = ["10.20.0.0/22"]
}

variable "egress_public_ip_name" {
  description = "Name of the static public IP used by AKS outbound traffic."
  type        = string
  default     = "retail-dev-aks-egress-pip"
}

variable "tags" {
  description = "Tags applied to Azure resources."
  type        = map(string)
  default = {
    Terraform = "true"
    Project   = "retail-store"
  }
}
