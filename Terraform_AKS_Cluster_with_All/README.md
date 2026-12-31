# End-to-end Azure AKS Terraform stack

This directory adapts the staged layout and RetailStore example from `Terraform_EKS_Cluster_with_All` to Azure. It provisions Azure infrastructure and applies Kubernetes manifests; it does **not** migrate the AWS-specific application code inside the upstream sample images.

## What is included

1. `01_VNet_terraform-manifests`: resource group, VNet, AKS node subnet, and static Standard Load Balancer egress IP.
2. `02_AKS_terraform-manifests_with_addons`: Standard AKS, autoscaled Azure Linux system/user pools, Azure CNI Overlay with Cilium, Entra ID RBAC, OIDC/workload identity, Key Vault CSI, Azure Policy, Managed Prometheus, Container Insights, and web app routing.
3. `03_Azure_Data_Plane_terraform-manifests`: MySQL Flexible Server, Cosmos DB for NoSQL, Azure Cache for Redis, PostgreSQL Flexible Server, Service Bus queue, and Key Vault secrets/RBAC.
4. `RetailStore_k8s_manifests_with_Data_Plane`: Kubernetes deployments, services, HPA/PDB, ingress, and Azure Key Vault CSI configuration.
5. `create-cluster.sh`, `deploy-workloads.sh`, and `destroy-cluster.sh`: staged create/deploy and reverse-order teardown.

The Terraform stages use separate local state files. Keep all stage directories together and retain their state; the later stages discover resources created by the earlier stages by configured names. Use a secured remote backend before team or production use. Terraform state contains sensitive database credentials and service connection data despite Key Vault storage.

## Prerequisites and access

- Terraform, Azure CLI (`az`), `kubectl`, and a signed-in Azure account: `az login`.
- Select the intended subscription before running scripts: `az account set --subscription <subscription-name-or-id>`.
- The Terraform principal needs rights to create the configured resources and role assignments (for example, appropriately scoped Owner or User Access Administrator permissions).
- Use non-overlapping VNet, pod, service, and connected-network address ranges.

The AKS API endpoint is public but restricted to the trusted CIDR allowlist supplied interactively to `create-cluster.sh` or `destroy-cluster.sh`. A separate restricted public CIDR is required for the Terraform runner's Key Vault access. Do not use `0.0.0.0/0` or `::/0`. Run the workflow from a runner whose public IP is included in the Key Vault allowlist.

## Create and deploy

Choose `dev`, `staging`, or `prod` using the environment variable; the default is `dev`:

```sh
ENVIRONMENT=dev ./create-cluster.sh
```

The workflow initializes and validates each Terraform stage, creates a saved plan, and asks for explicit approval before each apply. It proceeds in dependency order: VNet, AKS, data plane, then Kubernetes manifests. To apply the workloads again after infrastructure is already present:

```sh
./deploy-workloads.sh dev
```

`DEPLOY_VERIFICATION_PODS=true ./deploy-workloads.sh dev` additionally applies the optional database connectivity pods. Inspect the cluster with `kubectl get deployments,pods,services,ingress,hpa,pdb`. The HTTP ingress is applied by default; the HTTPS ingress manifest is provided as a template/example and requires a TLS certificate and host configuration before use.

The deployment script accepts optional image overrides: `CATALOG_IMAGE`, `CART_IMAGE`, `CHECKOUT_IMAGE`, `ORDERS_IMAGE`, and `UI_IMAGE`. For example, set `CART_IMAGE` and `ORDERS_IMAGE` to your own Azure-compatible images before invoking it. The overrides are applied after the manifests and are not stored in Terraform state.

## Important application compatibility limitation

The sample container images still come from the AWS RetailStore sample. Infrastructure substitutions do not make AWS SDK calls compatible with Azure services:

- The Cart image expects DynamoDB, not Cosmos DB.
- The Orders image expects SQS, not Service Bus.
- Azure endpoint and secret environment variables in the manifests are configuration scaffolding, not an application-code migration.

Therefore, create/deploy only proves the infrastructure and manifest application steps; it does **not** guarantee that Cart and Orders become healthy or that the full storefront works. Build and publish Azure-aware Cart and Orders images that use the Cosmos DB and Service Bus APIs, then pass them through `CART_IMAGE` and `ORDERS_IMAGE` (or update the deployment manifests) before expecting end-to-end application behavior.

## Azure service notes

- The Redis resource is `azurerm_redis_cache` (Azure Cache for Redis), not the newer Azure Managed Redis product. Confirm service availability and lifecycle suitability for the target subscription/region before use.
- MySQL, PostgreSQL, Cosmos DB, Redis, and Service Bus network access is restricted to the AKS static egress IP where supported by the selected resource configuration.
- Key Vault soft delete and purge protection are enabled. After Terraform destroy, the vault can remain recoverable as a soft-deleted resource and its name may not be immediately reusable.
- Database passwords, Cosmos keys, and the Service Bus connection string are stored in Key Vault and synced to Kubernetes by the Secrets Store CSI driver. Terraform state can still contain these values; protect state and plan files as sensitive data.

## Destroy

```sh
ENVIRONMENT=dev ./destroy-cluster.sh
```

The script asks before deleting Kubernetes resources and separately requires approval for each Terraform destroy plan. It removes workloads, then destroys the Azure data plane, AKS, and finally the VNet/resource group. Keep in mind the Key Vault soft-delete behavior described above.
