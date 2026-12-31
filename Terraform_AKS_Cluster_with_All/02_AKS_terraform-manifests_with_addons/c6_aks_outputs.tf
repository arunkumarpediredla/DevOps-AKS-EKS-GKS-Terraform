output "aks_cluster_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.main.name
}

output "aks_cluster_id" {
  description = "AKS cluster resource ID."
  value       = azurerm_kubernetes_cluster.main.id
}

output "aks_cluster_fqdn" {
  description = "AKS API server FQDN."
  value       = azurerm_kubernetes_cluster.main.fqdn
}

output "aks_egress_public_ip" {
  description = "Static AKS egress IP for data-plane firewall rules."
  value       = data.azurerm_public_ip.aks_egress.ip_address
}

output "aks_cluster_kubernetes_version" {
  description = "Kubernetes version running on AKS."
  value       = azurerm_kubernetes_cluster.main.kubernetes_version
}

output "aks_cluster_oidc_issuer_url" {
  description = "OIDC issuer URL for workload identity federation."
  value       = azurerm_kubernetes_cluster.main.oidc_issuer_url
}

output "aks_cluster_identity_principal_id" {
  description = "User-assigned managed identity principal ID."
  value       = azurerm_user_assigned_identity.aks.principal_id
}

output "aks_key_vault_csi_identity_object_id" {
  description = "Object ID of the AKS Key Vault CSI provider identity."
  value       = azurerm_kubernetes_cluster.main.key_vault_secrets_provider[0].secret_identity[0].object_id
}

output "aks_key_vault_csi_identity_client_id" {
  description = "Client ID of the AKS Key Vault CSI provider identity."
  value       = azurerm_kubernetes_cluster.main.key_vault_secrets_provider[0].secret_identity[0].client_id
}

output "aks_cluster_admin_principal_id" {
  description = "Terraform caller principal granted AKS Cluster Admin access."
  value       = data.azurerm_client_config.current.object_id
}

output "aks_system_node_pool_name" {
  description = "Name of the system node pool."
  value       = azurerm_kubernetes_cluster.main.default_node_pool[0].name
}

output "aks_user_node_pool_name" {
  description = "Name of the user node pool."
  value       = azurerm_kubernetes_cluster_node_pool.user.name
}

output "log_analytics_workspace_id" {
  description = "Resource ID of the cluster Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.aks.id
}

output "to_configure_kubectl" {
  description = "Azure CLI command to configure kubectl."
  value       = "az aks get-credentials --resource-group ${data.azurerm_resource_group.main.name} --name ${azurerm_kubernetes_cluster.main.name}"
}
