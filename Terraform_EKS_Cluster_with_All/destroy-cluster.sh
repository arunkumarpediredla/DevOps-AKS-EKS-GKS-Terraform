#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
export AWS_DEFAULT_REGION="ap-south-1"
EXPECTED_ACCOUNT_ID="642586420242"
STATE_BUCKET="tfstate-${EXPECTED_ACCOUNT_ID}-ap-south-1-jpjtof"

echo "Validating AWS credentials and account..."
if ! AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"; then
  echo "AWS credential validation failed. No resources were destroyed." >&2
  echo "Check the active AWS profile and credentials, then verify with: aws sts get-caller-identity" >&2
  exit 1
fi

if [ "$AWS_ACCOUNT_ID" != "$EXPECTED_ACCOUNT_ID" ]; then
  echo "AWS account mismatch: expected $EXPECTED_ACCOUNT_ID, but current credentials use $AWS_ACCOUNT_ID. No resources were destroyed." >&2
  exit 1
fi

if ! aws s3api head-bucket --bucket "$STATE_BUCKET" --region ap-south-1 >/dev/null 2>&1; then
  echo "Terraform state bucket '$STATE_BUCKET' is unavailable. No resources were destroyed." >&2
  echo "Restore the bucket and Terraform state before retrying; do not create an empty bucket and destroy from empty state." >&2
  exit 1
fi

echo "========================================="
echo "STEP-1: Destroy RetailStore AWS Dataplane"
echo "========================================="
terraform -chdir="$SCRIPT_DIR/03_AWS_Data_Plane_terraform-manifests" init -reconfigure
terraform -chdir="$SCRIPT_DIR/03_AWS_Data_Plane_terraform-manifests" destroy -auto-approve

echo
echo "==============================="
echo "STEP-2: Destroy EKS Cluster"
echo "==============================="
terraform -chdir="$SCRIPT_DIR/02_EKS_terraform-manifests_with_addons" init -reconfigure
terraform -chdir="$SCRIPT_DIR/02_EKS_terraform-manifests_with_addons" destroy -auto-approve

echo
echo "==============================="
echo "STEP-3: Destroy VPC"
echo "==============================="
terraform -chdir="$SCRIPT_DIR/01_VPC_terraform-manifests" init -reconfigure
terraform -chdir="$SCRIPT_DIR/01_VPC_terraform-manifests" destroy -auto-approve

echo
echo "✅ RetailStore AWS dataplane, EKS cluster, and VPC destroyed successfully!"
