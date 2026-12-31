#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENVIRONMENT="${1:-${ENVIRONMENT:-dev}}"
PROJECT_ID="${2:-${GCP_PROJECT_ID:-}}"

case "$ENVIRONMENT" in
  dev|staging|prod) ;;
  *)
    echo "Environment must be dev, staging, or prod." >&2
    exit 1
    ;;
esac

for command_name in gcloud kubectl terraform python3 sed find sort; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required to deploy the GKE workloads." >&2
    exit 1
  fi
done
if [[ -z "$PROJECT_ID" ]]; then
  PROJECT_ID="$(gcloud config get-value project 2>/dev/null)"
fi
if [[ -z "$PROJECT_ID" || "$PROJECT_ID" == "(unset)" || "$PROJECT_ID" == "REPLACE_WITH_YOUR_GCP_PROJECT_ID" ]]; then
  echo "Set GCP_PROJECT_ID or pass the Google Cloud project ID as the second argument." >&2
  exit 1
fi

GKE_DIR="$SCRIPT_DIR/02_GKE_terraform-manifests_with_addons"
DATA_DIR="$SCRIPT_DIR/03_GCP_Data_Plane_terraform-manifests"
MANIFEST_DIR="$SCRIPT_DIR/RetailStore_k8s_manifests_with_Data_Plane"

CLUSTER_NAME="$(terraform -chdir="$GKE_DIR" output -raw gke_cluster_name)"
REGION="$(terraform -chdir="$GKE_DIR" output -raw gke_cluster_location)"

gcloud container clusters get-credentials "$CLUSTER_NAME" \
  --region "$REGION" \
  --project "$PROJECT_ID"

apply_rendered() {
  local source_file="$1"
  shift
  sed "$@" "$source_file" | kubectl apply --server-side -f -
}

echo "Creating namespace service accounts with their Google Workload Identity bindings"
apply_rendered "$MANIFEST_DIR/02_RetailStore_Microservices/01_catalog/01_catalog_service_account.yaml" \
  -e "s|__CATALOG_GSA_EMAIL__|$(terraform -chdir="$DATA_DIR" output -raw catalog_service_account_email)|g"
apply_rendered "$MANIFEST_DIR/02_RetailStore_Microservices/02_cart/01_cart_service_account.yaml" \
  -e "s|__CARTS_GSA_EMAIL__|$(terraform -chdir="$DATA_DIR" output -raw carts_service_account_email)|g"
apply_rendered "$MANIFEST_DIR/02_RetailStore_Microservices/03_checkout/01_checkout_service_account.yaml" \
  -e "s|__CHECKOUT_GSA_EMAIL__|$(terraform -chdir="$DATA_DIR" output -raw checkout_service_account_email)|g"
apply_rendered "$MANIFEST_DIR/02_RetailStore_Microservices/04_orders/01_orders_service_account.yaml" \
  -e "s|__ORDERS_GSA_EMAIL__|$(terraform -chdir="$DATA_DIR" output -raw orders_service_account_email)|g"
apply_rendered "$MANIFEST_DIR/02_RetailStore_Microservices/05_ui/01_ui_service_account.yaml" \
  -e "s|__UI_GSA_EMAIL__|$(terraform -chdir="$DATA_DIR" output -raw ui_service_account_email)|g"

echo "Creating Kubernetes Secret objects from Secret Manager without printing secret values"
python3 - "$PROJECT_ID" "$DATA_DIR" <<'PY' | kubectl apply --server-side -f -
import base64
import json
import subprocess
import sys

project_id, data_dir = sys.argv[1:]

def terraform_output(name):
    result = subprocess.run(
        ["terraform", f"-chdir={data_dir}", "output", "-raw", name],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout.strip()

def secret_value(secret_id):
    result = subprocess.run(
        [
            "gcloud",
            "secrets",
            "versions",
            "access",
            "latest",
            f"--secret={secret_id}",
            f"--project={project_id}",
        ],
        check=True,
        capture_output=True,
    )
    return json.loads(result.stdout)

catalog = secret_value(terraform_output("catalog_mysql_secret_id"))
orders = secret_value(terraform_output("orders_postgresql_secret_id"))
redis_url = (
    "redis://"
    + terraform_output("checkout_redis_host")
    + ":"
    + terraform_output("checkout_redis_port")
)

secret_items = {
    "catalog-db": {
        "RETAIL_CATALOG_PERSISTENCE_USER": catalog["username"],
        "RETAIL_CATALOG_PERSISTENCE_PASSWORD": catalog["password"],
    },
    "orders-db": {
        "RETAIL_ORDERS_PERSISTENCE_USERNAME": orders["username"],
        "RETAIL_ORDERS_PERSISTENCE_PASSWORD": orders["password"],
    },
    "checkout-secrets": {
        "RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL": redis_url,
    },
    "carts-secrets": {},
    "orders-messaging": {},
}

objects = []
for name, values in secret_items.items():
    objects.append(
        {
            "apiVersion": "v1",
            "kind": "Secret",
            "metadata": {"name": name, "namespace": "default"},
            "type": "Opaque",
            "data": {
                key: base64.b64encode(value.encode("utf-8")).decode("ascii")
                for key, value in values.items()
            },
        }
    )
json.dump({"apiVersion": "v1", "kind": "List", "items": objects}, sys.stdout)
PY

apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/01_catalog/02_catalog_configmap.yaml.tmpl" \
  -e "s|__CATALOG_MYSQL_PRIVATE_IP__|$(terraform -chdir="$DATA_DIR" output -raw catalog_mysql_private_ip)|g"
apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/02_cart/02_cart_configmap.yaml.tmpl" \
  -e "s|__PROJECT_ID__|$PROJECT_ID|g" \
  -e "s|__CART_FIRESTORE_DATABASE__|$(terraform -chdir="$DATA_DIR" output -raw cart_firestore_database)|g"
apply_rendered \
  "$MANIFEST_DIR/02_RetailStore_Microservices/04_orders/02_orders_configmap.yaml.tmpl" \
  -e "s|__ORDERS_POSTGRES_PRIVATE_IP__|$(terraform -chdir="$DATA_DIR" output -raw orders_postgresql_private_ip)|g" \
  -e "s|__ORDERS_PUBSUB_TOPIC__|$(terraform -chdir="$DATA_DIR" output -raw orders_pubsub_topic)|g" \
  -e "s|__PROJECT_ID__|$PROJECT_ID|g"

apply_static_yaml_tree() {
  local directory="$1"
  local manifest
  while IFS= read -r manifest; do
    kubectl apply --server-side -f "$manifest"
  done < <(find "$directory" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' \) -print | LC_ALL=C sort)
}

apply_static_yaml_tree "$MANIFEST_DIR/02_RetailStore_Microservices"
apply_static_yaml_tree "$MANIFEST_DIR/04_HPA"
apply_static_yaml_tree "$MANIFEST_DIR/05_PDB"
kubectl apply --server-side -f "$MANIFEST_DIR/03_ingress/01_ingress_http_ip_mode.yaml"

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
echo "Workload manifests applied. Check status with: kubectl get deployments,pods,services,ingress,hpa,pdb"
echo "The default Cart and Orders images still use AWS DynamoDB/SQS; use Google Cloud-aware builds for those services."
