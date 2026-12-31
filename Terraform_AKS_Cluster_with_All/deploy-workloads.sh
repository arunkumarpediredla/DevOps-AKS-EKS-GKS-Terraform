#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENVIRONMENT="${1:-${ENVIRONMENT:-dev}}"

case "$ENVIRONMENT" in
  dev|staging|prod) ;;
  *)
    echo "Environment must be dev, staging, or prod." >&2
    exit 1
    ;;
esac

for command_name in az kubectl terraform sed find; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required to deploy the AKS workloads." >&2
    exit 1
  fi
done

AKS_DIR="$SCRIPT_DIR/02_AKS_terraform-manifests_with_addons"
VNET_DIR="$SCRIPT_DIR/01_VNet_terraform-manifests"
DATA_DIR="$SCRIPT_DIR/03_Azure_Data_Plane_terraform-manifests"
MANIFEST_DIR="$SCRIPT_DIR/RetailStore_k8s_manifests_with_Data_Plane"

if ! az account show >/dev/null 2>&1; then
  echo "Azure CLI is not signed in. Run 'az login' before continuing." >&2
  exit 1
fi

RESOURCE_GROUP="$(terraform -chdir="$VNET_DIR" output -raw resource_group_name)"
CLUSTER_NAME="$(terraform -chdir="$AKS_DIR" output -raw aks_cluster_name)"
KEY_VAULT_NAME="$(terraform -chdir="$DATA_DIR" output -raw key_vault_name)"
CSI_CLIENT_ID="$(terraform -chdir="$AKS_DIR" output -raw aks_key_vault_csi_identity_client_id)"
TENANT_ID="$(az account show --query tenantId --output tsv)"

az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$CLUSTER_NAME" \
  --overwrite-existing

apply_rendered() {
  local source_file="$1"
  shift
  sed "$@" "$source_file" | kubectl apply -f -
}

apply_static_yaml_tree() {
  local directory="$1"
  while IFS= read -r -d '' manifest; do
    kubectl apply -f "$manifest"
  done < <(find "$directory" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' \) -print0)
}

echo "Applying the Azure Key Vault CSI SecretProviderClass"
apply_rendered \
  "$MANIFEST_DIR/01_secretproviderclass/retailstore_keyvault_secretproviderclass.yaml.tmpl" \
  -e "s|__CSI_IDENTITY_CLIENT_ID__|$CSI_CLIENT_ID|g" \
  -e "s|__KEY_VAULT_NAME__|$KEY_VAULT_NAME|g" \
  -e "s|__TENANT_ID__|$TENANT_ID|g"

echo "Applying Azure-endpoint configuration and RetailStore workloads"
apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/01_catalog/05_catalog_mysql_externalname_service.yaml.tmpl" \
  -e "s|__CATALOG_MYSQL_FQDN__|$(terraform -chdir="$DATA_DIR" output -raw catalog_mysql_fqdn)|g"
apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/02_cart/02_cart_configmap.yaml.tmpl" \
  -e "s|__CART_COSMOS_ENDPOINT__|$(terraform -chdir="$DATA_DIR" output -raw cart_cosmos_endpoint)|g"
apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/04_orders/02_orders_configmap.yaml.tmpl" \
  -e "s|__ORDERS_POSTGRES_FQDN__|$(terraform -chdir="$DATA_DIR" output -raw orders_postgresql_fqdn)|g" \
  -e "s|__ORDERS_SERVICEBUS_QUEUE__|$(terraform -chdir="$DATA_DIR" output -raw orders_servicebus_queue)|g"

apply_static_yaml_tree "$MANIFEST_DIR/02_RetailStore_Microservices"
apply_static_yaml_tree "$MANIFEST_DIR/04_HPA"
apply_static_yaml_tree "$MANIFEST_DIR/05_PDB"
kubectl apply -f "$MANIFEST_DIR/03_ingress/01_ingress_http_ip_mode.yaml"

set_image_if_configured() {
  local image="$1"
  local deployment="$2"
  local container="$3"
  if [[ -n "$image" ]]; then
    kubectl set image "deployment/$deployment" "$container=$image"
  fi
}

set_image_if_configured "${CATALOG_IMAGE:-}" catalog catalog
set_image_if_configured "${CART_IMAGE:-}" carts carts
set_image_if_configured "${CHECKOUT_IMAGE:-}" checkout checkout
set_image_if_configured "${ORDERS_IMAGE:-}" orders orders
set_image_if_configured "${UI_IMAGE:-}" ui ui

if [[ "${DEPLOY_VERIFICATION_PODS:-false}" == "true" ]]; then
  apply_static_yaml_tree "$MANIFEST_DIR/04_Verification_Pods"
fi

echo
echo "Workload manifests were applied to AKS."
echo "Inspect status with: kubectl get deployments,pods,services,ingress,hpa,pdb"
echo "The default Cart and Orders images still use AWS DynamoDB and SQS integrations. Set CART_IMAGE and ORDERS_IMAGE to Azure-compatible builds before expecting those services to become healthy."
