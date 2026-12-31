output "resource_group_name" {
  description = "Resource group shared by the AKS and networking stages."
  value       = azurerm_resource_group.main.name
}

output "virtual_network_name" {
  description = "Virtual network containing the AKS node subnet."
  value       = azurerm_virtual_network.main.name
}

output "virtual_network_id" {
  description = "Resource ID of the AKS virtual network."
  value       = azurerm_virtual_network.main.id
}

output "aks_subnet_name" {
  description = "Name of the subnet for AKS nodes."
  value       = azurerm_subnet.aks.name
}

output "aks_subnet_id" {
  description = "Resource ID of the subnet for AKS nodes."
  value       = azurerm_subnet.aks.id
}

output "aks_egress_public_ip" {
  description = "Static public IP used by AKS outbound traffic."
  value       = azurerm_public_ip.aks_egress.ip_address
}
