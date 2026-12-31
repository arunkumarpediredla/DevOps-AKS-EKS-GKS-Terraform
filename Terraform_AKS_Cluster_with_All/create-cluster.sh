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

if ! command -v az >/dev/null 2>&1; then
  echo "Azure CLI is required. Install it and run 'az login' before continuing." >&2
  exit 1
fi
if ! az account show >/dev/null 2>&1; then
  echo "Azure CLI is not signed in. Run 'az login' before continuing." >&2
  exit 1
fi

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required to deploy the Kubernetes workloads." >&2
  exit 1
fi
if ! command -v terraform >/dev/null 2>&1; then
  echo "Terraform is required. Install Terraform and ensure it is on PATH." >&2
  exit 1
fi

read -r -p 'Trusted public CIDR list for AKS API (example ["203.0.113.10/32"]): ' API_CIDRS
read -r -p 'Terraform runner public CIDR list for Key Vault (example ["203.0.113.10/32"]): ' RUNNER_CIDRS

VNET_DIR="$SCRIPT_DIR/01_VNet_terraform-manifests"
AKS_DIR="$SCRIPT_DIR/02_AKS_terraform-manifests_with_addons"
DATA_DIR="$SCRIPT_DIR/03_Azure_Data_Plane_terraform-manifests"
VNET_VARS="$VNET_DIR/env/$ENVIRONMENT.tfvars"
AKS_VARS="$AKS_DIR/env/$ENVIRONMENT.tfvars"
DATA_VARS="$DATA_DIR/env/$ENVIRONMENT.tfvars"

for variables_file in "$VNET_VARS" "$AKS_VARS" "$DATA_VARS"; do
  if [[ ! -f "$variables_file" ]]; then
    echo "Missing environment variables file: $variables_file" >&2
    exit 1
  fi
done

confirm_and_apply() {
  local label="$1"
  local directory="$2"
  local answer
  read -r -p "Apply the reviewed $label Terraform plan? [y/N] " answer
  case "$answer" in
    y|Y|yes|YES)
      terraform -chdir="$directory" apply tfplan
      rm -f "$directory/tfplan"
      ;;
    *)
      echo "Stopped before applying $label." >&2
      exit 1
      ;;
  esac
}

prepare_plan() {
  local label="$1"
  local directory="$2"
  local variables_file="$3"
  shift 3

  echo
  echo "$label: initialize, validate, and plan"
  terraform -chdir="$directory" init
  terraform -chdir="$directory" validate
  terraform -chdir="$directory" plan -var-file="$variables_file" "$@" -out=tfplan
  PLAN_FILES+=("$directory/tfplan")
  confirm_and_apply "$label" "$directory"
}

prepare_plan "STEP 1 - Azure VNet and static AKS egress IP" "$VNET_DIR" "$VNET_VARS"

prepare_plan "STEP 2 - AKS cluster and managed add-ons" "$AKS_DIR" "$AKS_VARS" \
  -var="api_server_authorized_ip_ranges=$API_CIDRS"

CSI_OBJECT_ID="$(terraform -chdir="$AKS_DIR" output -raw aks_key_vault_csi_identity_object_id)"
prepare_plan "STEP 3 - Azure RetailStore data plane" "$DATA_DIR" "$DATA_VARS" \
  -var="key_vault_csi_identity_object_id=$CSI_OBJECT_ID" \
  -var="terraform_runner_ip_cidrs=$RUNNER_CIDRS"

echo
echo "STEP 4: Configure kubectl and deploy the RetailStore Kubernetes manifests"
"$SCRIPT_DIR/deploy-workloads.sh" "$ENVIRONMENT"

echo
echo "Infrastructure provisioning completed. Review the application image compatibility notes before treating the sample app as production-ready."
