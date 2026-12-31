environment_name      = "dev"
business_division     = "retail"
resource_group_name   = "retail-dev-aks-rg"
virtual_network_name  = "retail-dev-aks-vnet"
aks_subnet_name       = "aks-nodes"
egress_public_ip_name = "retail-dev-aks-egress-pip"
cluster_name          = "aksdemo"

# Set api_server_authorized_ip_ranges to your trusted public IP CIDR(s) at plan time.
system_node_vm_size = "Standard_D2s_v5"
system_node_count   = 2
user_node_vm_size   = "Standard_D2s_v5"
user_node_min_count = 1
user_node_max_count = 3
