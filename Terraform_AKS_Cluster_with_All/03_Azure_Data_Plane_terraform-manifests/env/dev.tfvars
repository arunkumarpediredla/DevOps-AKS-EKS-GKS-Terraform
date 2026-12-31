environment_name               = "dev"
business_division              = "retail"
resource_group_name            = "retail-dev-aks-rg"
egress_public_ip_name          = "retail-dev-aks-egress-pip"
mysql_admin_username           = "retail_admin"
postgres_admin_username        = "retail_admin"
cosmos_container_partition_key = "/customerId"

# Add the public CIDR(s) of the workstation or CI runner executing Terraform.
# Example: terraform_runner_ip_cidrs = ["203.0.113.10/32"]
