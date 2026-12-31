# End-to-end Google Kubernetes Engine Terraform stack

The requested folder name uses `GKS`; the managed Kubernetes service provisioned here is **GKE (Google Kubernetes Engine)**. The stages mirror the existing EKS/AKS project layout:

1. `01_VPC_terraform-manifests`: custom-mode VPC, GKE node subnet with secondary ranges, Cloud Router/NAT with a static outbound IP, required APIs, and Private Service Access.
2. `02_GKE_terraform-manifests_with_addons`: regional Standard GKE cluster, private nodes, allowlisted public control-plane endpoint, autoscaling node pool, Workload Identity, Dataplane V2/Cilium, managed Prometheus, Cloud Logging/Monitoring, HTTP load balancing, Persistent Disk CSI, and Cloud Storage FUSE.
3. `03_GCP_Data_Plane_terraform-manifests`: Cloud SQL for MySQL and PostgreSQL, Firestore Native, Memorystore for Redis, Pub/Sub, Secret Manager, workload service accounts, IAM, and Workload Identity bindings.
4. `RetailStore_k8s_manifests_with_Data_Plane`: RetailStore Kubernetes workloads, service accounts, HPA/PDB, ingress, and optional connectivity pods.
5. `create-cluster.sh`, `deploy-workloads.sh`, and `destroy-cluster.sh`: staged provisioning, workload deployment, and reverse-order teardown.

## Prerequisites

- A Google Cloud project with billing enabled.
- Terraform, Google Cloud CLI (`gcloud`), `kubectl`, Python 3, and the GKE auth plugin.
- Google Cloud user credentials and Application Default Credentials:

```sh
gcloud auth login
gcloud auth application-default login
gcloud config set project YOUR_PROJECT_ID
```

The deploying identity needs permission to enable APIs, manage VPC/GKE/Cloud SQL/Firestore/Memorystore/Pub/Sub/Secret Manager resources, and create project/service-account IAM bindings. The `deploy-workloads.sh` caller also needs `roles/secretmanager.secretAccessor` on the two generated database credential secrets. Review and scope IAM to your organization’s standards before use.

Set `GCP_PROJECT_ID` or set the active `gcloud` project. The scripts override the placeholder project ID in the environment tfvars files. Select an environment with `ENVIRONMENT=dev`, `staging`, or `prod`; the default is `dev`. Each environment has independent names and CIDR ranges.

## Create the stack

The public Kubernetes API endpoint is limited to the CIDRs you enter at runtime. Enter valid HCL list syntax, for example `["203.0.113.10/32"]`; unrestricted ranges are rejected.

```sh
ENVIRONMENT=dev GCP_PROJECT_ID=your-project-id ./create-cluster.sh
```

The script initializes and validates each stage, generates a saved Terraform plan, and asks for explicit approval before applying it. Stages run in dependency order: VPC/networking, GKE, data plane, and Kubernetes workloads. It does not deploy resources automatically without the plan approvals.

To deploy or re-apply workloads after infrastructure exists:

```sh
./deploy-workloads.sh dev your-project-id
```

Optional image overrides are `CATALOG_IMAGE`, `CART_IMAGE`, `CHECKOUT_IMAGE`, `ORDERS_IMAGE`, and `UI_IMAGE`. Set `DEPLOY_VERIFICATION_PODS=true` to apply the optional Cloud SQL and Redis connectivity pods. Inspect deployment status with `kubectl get deployments,pods,services,ingress,hpa,pdb`.

The HTTP ingress uses the GKE `gce` ingress class and a NEG-enabled UI service. GKE provisions its external load balancer asynchronously. The HTTPS manifest is an example only and needs a configured TLS certificate/host before use.

## AWS-to-Google Cloud service mapping

| AWS EKS example | Google Cloud implementation |
|---|---|
| VPC, private subnets, NAT Gateway | Custom VPC, private GKE subnet, Cloud Router/NAT |
| EKS | Regional GKE Standard |
| RDS MySQL | Cloud SQL for MySQL |
| DynamoDB | Firestore Native |
| ElastiCache Redis | Memorystore for Redis |
| RDS PostgreSQL | Cloud SQL for PostgreSQL |
| SQS | Pub/Sub |
| Secrets Manager | Secret Manager |
| IAM Roles for Service Accounts | GKE Workload Identity |

Cloud SQL uses private IP through Private Service Access. GKE nodes have no external IPs and egress through the static Cloud NAT address. Firestore and Pub/Sub use Google APIs with workload identities. The sample Redis instance is Basic tier with in-transit encryption disabled; it is a dev/test starting point, not a production security profile.

## Application compatibility limitation

The sample container images remain the AWS RetailStore images. Infrastructure and environment-variable substitutions do not translate AWS SDK integrations:

- Cart expects DynamoDB; Firestore has a different API and data model.
- Orders expects SQS; Pub/Sub is not API-compatible.

The Terraform and Kubernetes provisioning steps do not guarantee those services will become healthy. Build and publish Google Cloud-aware Cart and Orders images, then pass them with `CART_IMAGE` and `ORDERS_IMAGE` (or update the deployments) before expecting end-to-end storefront functionality. Verify SQL TLS and application-specific database settings against your chosen images as well.

## State and costs

Each Terraform stage uses local state in its own folder. Keep the three states together, back them up, and configure a secured remote backend before team or production use. Terraform state and saved plans can contain database credentials even though the workflow also stores credentials in Secret Manager. Do not commit state files or plan files.

The dev regional cluster has one autoscaled node per zone at minimum, plus two Cloud SQL instances and Memorystore; it can incur material ongoing cost. The prod tfvars use larger Cloud SQL tiers, and the sample database/Redis durability, deletion protection, and ingress settings need a production review.

## Destroy

```sh
ENVIRONMENT=dev GCP_PROJECT_ID=your-project-id ./destroy-cluster.sh
```

The script asks before deleting Kubernetes resources and separately approves each Terraform destroy plan. It deletes workloads, then the Google Cloud data plane, GKE, and finally the VPC/network resources. Firestore deletion permanently removes its database and data; export anything that must be retained before approving destruction.
