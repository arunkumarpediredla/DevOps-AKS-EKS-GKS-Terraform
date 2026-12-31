environment_name      = "prod"
business_division     = "retail"
resource_group_name   = "retail-prod-aks-rg"
virtual_network_name  = "retail-prod-aks-vnet"
aks_subnet_name       = "aks-nodes"
egress_public_ip_name = "retail-prod-aks-egress-pip"
cluster_name          = "aksdemo"

system_node_vm_size = "Standard_D4s_v5"
system_node_count   = 3
user_node_vm_size   = "Standard_D4s_v5"
user_node_min_count = 2
user_node_max_count = 10
