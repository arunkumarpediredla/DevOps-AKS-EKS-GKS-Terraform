# Amazon EKS with Terraform

This project provisions a complete AWS environment for the AWS Retail Store sample application using Terraform.

The infrastructure is deployed in three stages:

1. **VPC** - Creates the network and private/public subnets.
2. **EKS** - Creates the EKS cluster, managed node group, IAM roles, and Kubernetes add-ons.
3. **AWS data plane** - Creates the application databases and AWS services used by the Retail Store workloads.

The Kubernetes manifests for the application are stored in `RetailStore_k8s_manifests_with_Data_Plane/`.

## Architecture

- AWS region: `ap-south-1`
- Terraform environment: `dev`
- VPC CIDR: `10.0.0.0/16`
- EKS cluster: `eksdemo1`
- Kubernetes version: `1.34`
- Worker node type: `t3.small`
- Capacity type: `ON_DEMAND`
- State bucket: `tfstate-642586420242-ap-south-1-jpjtof`

### Infrastructure components

- VPC, public subnets, private subnets, NAT gateway, Internet gateway, and route tables
- Private EKS managed node group
- EKS Pod Identity Agent
- AWS Load Balancer Controller
- Amazon EBS CSI driver
- Secrets Store CSI driver and AWS Secrets Manager provider
- ExternalDNS
- Amazon RDS MySQL for the Catalog service
- Amazon DynamoDB for the Cart service
- Amazon ElastiCache Redis for the Checkout service
- Amazon RDS PostgreSQL for the Orders service
- Amazon SQS for the Orders service

The Terraform configurations use an S3 remote backend with state locking. Each stage stores its state under a separate key:

| Stage | State key |
| --- | --- |
| VPC | `vpc/dev/terraform.tfstate` |
| EKS | `eks/dev/terraform.tfstate` |
| AWS data plane | `retail-persistent-endpoints/dev/terraform.tfstate` |

## Prerequisites

Install and configure the following tools:

- [Terraform](https://developer.hashicorp.com/terraform) `>= 1.12.0`
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [Helm](https://helm.sh/docs/intro/install/)

AWS CLI credentials must have permission to create and delete the resources referenced by this project, including VPC, EC2, EKS, IAM, S3, RDS, DynamoDB, ElastiCache, KMS, and SQS resources.

Verify the active AWS identity before deployment:

```bash
aws sts get-caller-identity
aws configure list
```

The helper scripts are currently configured for AWS account `642586420242`. Deployment stops if the active credentials belong to another account.

## Deploy

Run the deployment script from this directory:

```bash
cd Terraform_EKS_Cluster_with_All
chmod +x create-cluster.sh destroy-cluster.sh
./create-cluster.sh
```

The script:

1. Validates the AWS account.
2. Creates or updates the S3 Terraform state bucket.
3. Applies the VPC configuration.
4. Applies the EKS configuration.
5. Applies the AWS data-plane configuration.

Each Terraform stage is also available for manual deployment:

```bash
cd 01_VPC_terraform-manifests
terraform init -reconfigure
terraform plan
terraform apply

cd ../02_EKS_terraform-manifests_with_addons
terraform init -reconfigure
terraform plan
terraform apply

cd ../03_AWS_Data_Plane_terraform-manifests
terraform init -reconfigure
terraform plan
terraform apply
```

Run the stages in this order because later stages consume remote state and outputs from earlier stages.

## Connect to the cluster

After the EKS stage completes, configure `kubectl`:

```bash
aws eks --region ap-south-1 update-kubeconfig --name eksdemo1
kubectl get nodes
kubectl get pods --all-namespaces
```

The EKS cluster endpoint is public. The public endpoint CIDR is currently open to `0.0.0.0/0`; restrict `cluster_endpoint_public_access_cidrs` for a production environment.

## Deploy the Retail Store application

After all Terraform stages complete, deploy the Kubernetes application manifests:

```bash
kubectl apply -f RetailStore_k8s_manifests_with_Data_Plane/01_secretproviderclass
kubectl apply -f RetailStore_k8s_manifests_with_Data_Plane/02_RetailStore_Microservices
kubectl apply -f RetailStore_k8s_manifests_with_Data_Plane/03_ingress
kubectl apply -f RetailStore_k8s_manifests_with_Data_Plane/04_HPA
kubectl apply -f RetailStore_k8s_manifests_with_Data_Plane/05_PDB
```

Useful verification commands:

```bash
kubectl get deployments
kubectl get pods
kubectl get services
kubectl get ingress
kubectl get hpa
kubectl get pdb
```

## Modify configuration

The default values are maintained in these files:

| Configuration | File |
| --- | --- |
| VPC and environment | `01_VPC_terraform-manifests/terraform.tfvars` |
| EKS cluster and nodes | `02_EKS_terraform-manifests_with_addons/terraform.tfvars` |
| AWS data plane | `03_AWS_Data_Plane_terraform-manifests/c2_variables.tf` |

For example, common EKS changes include:

- `cluster_name`
- `cluster_version`
- `node_instance_types`
- `node_capacity_type`
- `node_disk_size`
- `cluster_endpoint_public_access_cidrs`

The backend bucket, AWS account check, AWS region, and state keys are hardcoded in the Terraform and helper scripts. Change them consistently before deploying to another AWS account or region.

## Destroy

Destroy resources in the reverse order to avoid dependency and remote-state issues:

```bash
./destroy-cluster.sh
```

The script validates credentials and confirms that the state bucket exists before destroying the data plane, EKS cluster, and VPC.

To destroy stages manually:

```bash
terraform -chdir=03_AWS_Data_Plane_terraform-manifests init -reconfigure
terraform -chdir=03_AWS_Data_Plane_terraform-manifests destroy

terraform -chdir=02_EKS_terraform-manifests_with_addons init -reconfigure
terraform -chdir=02_EKS_terraform-manifests_with_addons destroy

terraform -chdir=01_VPC_terraform-manifests init -reconfigure
terraform -chdir=01_VPC_terraform-manifests destroy
```

If a Kubernetes application or IAM workload is installed but not managed by Terraform, remove it before destroying EKS.

## Cost and safety notes

- This configuration creates billable AWS resources, including NAT gateway, EKS, EC2 nodes, RDS, ElastiCache, and SQS.
- The scripts use `-auto-approve`; review `terraform plan` output carefully before running them.
- The scripts are account-specific and should not be shared with credentials for other AWS accounts.
- Back up the S3 Terraform state and enable appropriate access controls before using this project for production.
