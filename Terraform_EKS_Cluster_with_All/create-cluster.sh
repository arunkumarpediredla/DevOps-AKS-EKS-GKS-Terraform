#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
export AWS_DEFAULT_REGION="ap-south-1"
EXPECTED_ACCOUNT_ID="642586420242"
AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
if [ "$AWS_ACCOUNT_ID" != "$EXPECTED_ACCOUNT_ID" ]; then
  echo "AWS account mismatch: backend bucket is configured for account $EXPECTED_ACCOUNT_ID, but current credentials use $AWS_ACCOUNT_ID." >&2
  exit 1
fi
STATE_BUCKET="tfstate-${AWS_ACCOUNT_ID}-ap-south-1-jpjtof"
STATE_BUCKET_REGION="ap-south-1"

echo "========================================"
echo "Ensure Terraform state bucket is ready"
echo "========================================"
if aws s3api head-bucket --bucket "$STATE_BUCKET" --region "$STATE_BUCKET_REGION" >/dev/null 2>&1; then
  echo "Using existing state bucket: $STATE_BUCKET"
else
  echo "Creating state bucket: $STATE_BUCKET"
  if ! aws s3api create-bucket \
    --bucket "$STATE_BUCKET" \
    --region "$STATE_BUCKET_REGION" \
    --create-bucket-configuration "LocationConstraint=$STATE_BUCKET_REGION"; then
    echo "Failed to create state bucket. Confirm the bucket name is available and this identity can create S3 buckets." >&2
    exit 1
  fi
fi

aws s3api put-public-access-block \
  --bucket "$STATE_BUCKET" \
  --region "$STATE_BUCKET_REGION" \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-versioning \
  --bucket "$STATE_BUCKET" \
  --region "$STATE_BUCKET_REGION" \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption \
  --bucket "$STATE_BUCKET" \
  --region "$STATE_BUCKET_REGION" \
  --server-side-encryption-configuration \
    '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

echo "==============================="
echo "STEP-1: Create VPC using Terraform"
echo "==============================="
cd "$SCRIPT_DIR/01_VPC_terraform-manifests"
terraform init -reconfigure
terraform apply -auto-approve

echo
echo "==============================="
echo "STEP-2: Create EKS Cluster using Terraform"
echo "==============================="
cd "$SCRIPT_DIR/02_EKS_terraform-manifests_with_addons"
terraform init -reconfigure
terraform apply -auto-approve

echo
echo "✅ EKS Cluster and VPC creation completed successfully!"


echo "============================================================"
echo "STEP-3: Create RetailStore AWS Dataplane using Terraform"
echo "============================================================"
cd "$SCRIPT_DIR/03_AWS_Data_Plane_terraform-manifests"
terraform init -reconfigure
terraform apply -auto-approve

echo
echo "RetailStore AWS Dataplance (RDS MySQL, RDS PostgreSQL, Elasticcache, SQS) creation completed successfully!"