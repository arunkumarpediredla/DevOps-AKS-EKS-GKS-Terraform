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
  description = "Existing resource group created by the VNet stage."
  type        = string
  default     = "retail-dev-aks-rg"
}

variable "egress_public_ip_name" {
  description = "Static public IP assigned to AKS outbound traffic."
  type        = string
  default     = "retail-dev-aks-egress-pip"
}

variable "key_vault_csi_identity_object_id" {
  description = "Object ID of the AKS Key Vault CSI add-on identity."
  type        = string
}

variable "terraform_runner_ip_cidrs" {
  description = "CIDR allowlist for the Terraform runner to create/read Key Vault secrets."
  type        = list(string)

  validation {
    condition = length(var.terraform_runner_ip_cidrs) > 0 && alltrue([
      for range in var.terraform_runner_ip_cidrs :
      can(cidrhost(range, 0)) && range != "0.0.0.0/0" && range != "::/0"
    ])
    error_message = "Provide at least one valid, restricted Terraform runner CIDR; unrestricted ranges are not allowed."
  }
}

variable "mysql_admin_username" {
  description = "Administrator username for the catalog MySQL server."
  type        = string
  default     = "retail_admin"
}

variable "postgres_admin_username" {
  description = "Administrator username for the orders PostgreSQL server."
  type        = string
  default     = "retail_admin"
}

variable "cosmos_container_partition_key" {
  description = "Partition key path for the cart Cosmos DB container."
  type        = string
  default     = "/customerId"
}

variable "tags" {
  description = "Tags applied to Azure resources."
  type        = map(string)
  default = {
    Terraform = "true"
    Project   = "retail-store"
  }
}
