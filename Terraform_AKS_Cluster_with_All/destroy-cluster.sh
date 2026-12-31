#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENVIRONMENT="${ENVIRONMENT:-dev}"
PLAN_FILES=()

cleanup_plans() {
  if ((${#PLAN_FILES[@]})); then
    rm -f -- "${PLAN_FILES[@]}"
  fi
}
trap cleanup_plans EXIT

case "$ENVIRONMENT" in
  dev|staging|prod) ;;
  *)
    echo "ENVIRONMENT must be dev, staging, or prod." >&2
    exit 1
    ;;
esac

for command_name in az kubectl terraform find; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required to destroy this AKS environment." >&2
    exit 1
  fi
done
if ! az account show >/dev/null 2>&1; then
  echo "Sign in to the intended Azure subscription with 'az login' before destroying resources." >&2
  exit 1
fi

VNET_DIR="$SCRIPT_DIR/01_VNet_terraform-manifests"
AKS_DIR="$SCRIPT_DIR/02_AKS_terraform-manifests_with_addons"
DATA_DIR="$SCRIPT_DIR/03_Azure_Data_Plane_terraform-manifests"
MANIFEST_DIR="$SCRIPT_DIR/RetailStore_k8s_manifests_with_Data_Plane"
VNET_VARS="$VNET_DIR/env/$ENVIRONMENT.tfvars"
AKS_VARS="$AKS_DIR/env/$ENVIRONMENT.tfvars"
DATA_VARS="$DATA_DIR/env/$ENVIRONMENT.tfvars"

for variables_file in "$VNET_VARS" "$AKS_VARS" "$DATA_VARS"; do
  if [[ ! -f "$variables_file" ]]; then
    echo "Missing environment variables file: $variables_file" >&2
    exit 1
  fi
done

read -r -p 'Trusted public CIDR list for AKS API (example ["203.0.113.10/32"]): ' API_CIDRS
read -r -p 'Terraform runner public CIDR list for Key Vault (example ["203.0.113.10/32"]): ' RUNNER_CIDRS

RESOURCE_GROUP="$(terraform -chdir="$VNET_DIR" output -raw resource_group_name)"
CLUSTER_NAME="$(terraform -chdir="$AKS_DIR" output -raw aks_cluster_name)"
CSI_OBJECT_ID="$(terraform -chdir="$AKS_DIR" output -raw aks_key_vault_csi_identity_object_id)"

az aks get-credentials \
  --resource-group "$RESOURCE_GROUP" \
  --name "$CLUSTER_NAME" \
  --overwrite-existing

confirm_workload_removal() {
  local answer
  read -r -p "Delete RetailStore Kubernetes resources from $CLUSTER_NAME? [y/N] " answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *)
      echo "Stopped before deleting Kubernetes resources." >&2
      exit 1
      ;;
  esac
}

delete_manifest_tree() {
  local directory="$1"
  while IFS= read -r -d '' manifest; do
    kubectl delete --ignore-not-found=true -f "$manifest"
  done < <(find "$directory" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' \) -print0)
}

confirm_workload_removal
delete_manifest_tree "$MANIFEST_DIR/04_Verification_Pods"
delete_manifest_tree "$MANIFEST_DIR/03_ingress"
delete_manifest_tree "$MANIFEST_DIR/05_PDB"
delete_manifest_tree "$MANIFEST_DIR/04_HPA"
delete_manifest_tree "$MANIFEST_DIR/02_RetailStore_Microservices"
kubectl delete secretproviderclass retailstore-keyvault-secrets --ignore-not-found=true
kubectl delete service catalog-mysql --ignore-not-found=true

destroy_stage() {
  local label="$1"
  local directory="$2"
  local variables_file="$3"
  local answer
  shift 3

  echo
  echo "$label: initialize, validate, and plan destruction"
  terraform -chdir="$directory" init
  terraform -chdir="$directory" validate
  terraform -chdir="$directory" plan -destroy -var-file="$variables_file" "$@" -out=destroy.tfplan
  PLAN_FILES+=("$directory/destroy.tfplan")
  read -r -p "Apply the reviewed $label destroy plan? [y/N] " answer
  case "$answer" in
    y|Y|yes|YES)
      terraform -chdir="$directory" apply destroy.tfplan
      rm -f "$directory/destroy.tfplan"
      ;;
    *)
      echo "Stopped before destroying $label." >&2
      exit 1
      ;;
  esac
}

destroy_stage "Azure data plane" "$DATA_DIR" "$DATA_VARS" \
  -var="key_vault_csi_identity_object_id=$CSI_OBJECT_ID" \
  -var="terraform_runner_ip_cidrs=$RUNNER_CIDRS"
destroy_stage "AKS cluster and managed add-ons" "$AKS_DIR" "$AKS_VARS" \
  -var="api_server_authorized_ip_ranges=$API_CIDRS"
destroy_stage "Azure VNet and resource group" "$VNET_DIR" "$VNET_VARS"

echo
echo "Kubernetes workloads, Azure data plane, AKS, and networking were destroyed."
echo "The Key Vault has purge protection and soft-delete enabled; it may remain recoverable in Azure after Terraform destruction."
