#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENVIRONMENT="${ENVIRONMENT:-dev}"
PROJECT_ID="${GCP_PROJECT_ID:-}"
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

for command_name in terraform gcloud kubectl find sort; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required to destroy this GKE environment." >&2
    exit 1
  fi
done
if [[ -z "$PROJECT_ID" ]]; then
  PROJECT_ID="$(gcloud config get-value project 2>/dev/null)"
fi
if [[ -z "$PROJECT_ID" || "$PROJECT_ID" == "(unset)" || "$PROJECT_ID" == "REPLACE_WITH_YOUR_GCP_PROJECT_ID" ]]; then
  echo "Set GCP_PROJECT_ID or select a project with 'gcloud config set project PROJECT_ID'." >&2
  exit 1
fi
if ! gcloud auth application-default print-access-token >/dev/null 2>&1; then
  echo "Terraform needs Application Default Credentials. Run 'gcloud auth application-default login'." >&2
  exit 1
fi

read -r -p 'Trusted public CIDRs for the GKE API (HCL list, e.g. ["203.0.113.10/32"]): ' API_CIDRS

NETWORK_DIR="$SCRIPT_DIR/01_VPC_terraform-manifests"
GKE_DIR="$SCRIPT_DIR/02_GKE_terraform-manifests_with_addons"
DATA_DIR="$SCRIPT_DIR/03_GCP_Data_Plane_terraform-manifests"
MANIFEST_DIR="$SCRIPT_DIR/RetailStore_k8s_manifests_with_Data_Plane"
NETWORK_VARS="$NETWORK_DIR/env/$ENVIRONMENT.tfvars"
GKE_VARS="$GKE_DIR/env/$ENVIRONMENT.tfvars"
DATA_VARS="$DATA_DIR/env/$ENVIRONMENT.tfvars"

for variables_file in "$NETWORK_VARS" "$GKE_VARS" "$DATA_VARS"; do
  if [[ ! -f "$variables_file" ]]; then
    echo "Missing environment variables file: $variables_file" >&2
    exit 1
  fi
done

CLUSTER_NAME="$(terraform -chdir="$GKE_DIR" output -raw gke_cluster_name)"
REGION="$(terraform -chdir="$GKE_DIR" output -raw gke_cluster_location)"
gcloud container clusters get-credentials "$CLUSTER_NAME" \
  --region "$REGION" \
  --project "$PROJECT_ID"

read -r -p "Delete RetailStore Kubernetes resources from $CLUSTER_NAME? [y/N] " answer
case "$answer" in
  y|Y|yes|YES) ;;
  *)
    echo "Stopped before deleting Kubernetes resources." >&2
    exit 1
    ;;
esac

delete_manifest_tree() {
  local directory="$1"
  local manifest
  while IFS= read -r manifest; do
    kubectl delete --ignore-not-found=true -f "$manifest"
  done < <(find "$directory" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' \) -print | LC_ALL=C sort -r)
}

delete_manifest_tree "$MANIFEST_DIR/04_Verification_Pods"
delete_manifest_tree "$MANIFEST_DIR/03_ingress"
delete_manifest_tree "$MANIFEST_DIR/05_PDB"
delete_manifest_tree "$MANIFEST_DIR/04_HPA"
delete_manifest_tree "$MANIFEST_DIR/02_RetailStore_Microservices"
kubectl delete secret catalog-db orders-db checkout-secrets carts-secrets orders-messaging --ignore-not-found=true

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
  terraform -chdir="$directory" plan -destroy \
    -var-file="$variables_file" \
    -var="project_id=$PROJECT_ID" \
    "$@" \
    -out=destroy.tfplan
  PLAN_FILES+=("$directory/destroy.tfplan")
  read -r -p "Apply the reviewed $label destroy plan? [y/N] " answer
  case "$answer" in
    y|Y|yes|YES)
      terraform -chdir="$directory" apply destroy.tfplan
      ;;
    *)
      echo "Stopped before destroying $label." >&2
      exit 1
      ;;
  esac
}

destroy_stage "Google Cloud data plane" "$DATA_DIR" "$DATA_VARS"
destroy_stage "GKE cluster and managed add-ons" "$GKE_DIR" "$GKE_VARS" \
  -var="api_server_authorized_ip_ranges=$API_CIDRS"
destroy_stage "Google Cloud VPC and networking" "$NETWORK_DIR" "$NETWORK_VARS"

echo
echo "Kubernetes workloads, Google Cloud data plane, GKE, and VPC networking were destroyed."
