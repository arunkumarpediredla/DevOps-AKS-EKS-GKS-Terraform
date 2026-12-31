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

if [[ -z "$PROJECT_ID" ]]; then
  PROJECT_ID="$(gcloud config get-value project 2>/dev/null)"
fi
if [[ -z "$PROJECT_ID" || "$PROJECT_ID" == "(unset)" || "$PROJECT_ID" == "REPLACE_WITH_YOUR_GCP_PROJECT_ID" ]]; then
  echo "Set GCP_PROJECT_ID or select a project with 'gcloud config set project PROJECT_ID'." >&2
  exit 1
fi

for command_name in terraform gcloud kubectl python3; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required. Install it and retry." >&2
    exit 1
  fi
done
if ! gcloud auth application-default print-access-token >/dev/null 2>&1; then
  echo "Terraform needs Application Default Credentials. Run 'gcloud auth application-default login'." >&2
  exit 1
fi

read -r -p 'Trusted public CIDRs for the GKE API (HCL list, e.g. ["203.0.113.10/32"]): ' API_CIDRS

NETWORK_DIR="$SCRIPT_DIR/01_VPC_terraform-manifests"
GKE_DIR="$SCRIPT_DIR/02_GKE_terraform-manifests_with_addons"
DATA_DIR="$SCRIPT_DIR/03_GCP_Data_Plane_terraform-manifests"
NETWORK_VARS="$NETWORK_DIR/env/$ENVIRONMENT.tfvars"
GKE_VARS="$GKE_DIR/env/$ENVIRONMENT.tfvars"
DATA_VARS="$DATA_DIR/env/$ENVIRONMENT.tfvars"

for variables_file in "$NETWORK_VARS" "$GKE_VARS" "$DATA_VARS"; do
  if [[ ! -f "$variables_file" ]]; then
    echo "Missing environment variables file: $variables_file" >&2
    exit 1
  fi
done

apply_plan() {
  local label="$1"
  local directory="$2"
  local answer
  read -r -p "Apply the reviewed $label plan? [y/N] " answer
  case "$answer" in
    y|Y|yes|YES)
      terraform -chdir="$directory" apply tfplan
      ;;
    *)
      echo "Stopped before applying $label." >&2
      exit 1
      ;;
  esac
}

plan_and_apply() {
  local label="$1"
  local directory="$2"
  local variables_file="$3"
  shift 3

  echo
  echo "$label: initialize, validate, and plan"
  terraform -chdir="$directory" init
  terraform -chdir="$directory" validate
  terraform -chdir="$directory" plan \
    -var-file="$variables_file" \
    -var="project_id=$PROJECT_ID" \
    "$@" \
    -out=tfplan
  PLAN_FILES+=("$directory/tfplan")
  apply_plan "$label" "$directory"
}

plan_and_apply "STEP 1 - Google Cloud VPC, NAT, and private service networking" \
  "$NETWORK_DIR" "$NETWORK_VARS"
plan_and_apply "STEP 2 - regional GKE cluster and managed add-ons" \
  "$GKE_DIR" "$GKE_VARS" \
  -var="api_server_authorized_ip_ranges=$API_CIDRS"
plan_and_apply "STEP 3 - Google Cloud RetailStore data plane" \
  "$DATA_DIR" "$DATA_VARS"

echo
echo "STEP 4: Configure kubectl and deploy RetailStore manifests"
"$SCRIPT_DIR/deploy-workloads.sh" "$ENVIRONMENT" "$PROJECT_ID"

echo
echo "Provisioning and manifest deployment completed. See the README for application image compatibility notes."
