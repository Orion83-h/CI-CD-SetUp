# CI/CD Set Up

Terraform configurations that provision the AWS infrastructure for a CI/CD
pipeline environment: a VPC, S3 buckets for storing scan/security reports, and
EC2 servers running Jenkins, Nexus, Minikube, and related tooling.

## Project Layout

Each subdirectory is a standalone Terraform root module — initialize and apply
them separately, in the order below.

| Directory | Purpose |
|---|---|
| `Network/` | VPC networking: VPC, public/private subnets across two AZs, internet gateway, NAT gateway, and route tables. |
| `s3-bucket/` | Standalone S3 bucket (`trivy-reports-<random>`) with versioning and lifecycle rules for Trivy scan reports. |
| `tera4m-server-config1/` | Three EC2 instances (Jenkins, Nexus, Minikube) in one subnet, each provisioned via cloud-init user-data scripts. Also creates its own S3 scan-reports bucket and a Jenkins IAM role. |
| `tera4m-server-config2/` | Single EC2 instance (Jenkins) running Jenkins + Minikube + ArgoCD in one box, with its own S3 bucket and IAM role. An earlier/simpler variant of config1. |

## 1. `Network/` — VPC and Networking

Creates the custom VPC that the server configs deploy into.

- `vpc.tf` — VPC, internet gateway, public and private route tables with associations
- `subnet.tf` — 2 public + 2 private subnets across `us-east-1a`/`us-east-1b`
- `nat-gateway.tf` — EIP + NAT gateway so private subnets can reach the internet

Deploy first, then copy the output subnet/VPC IDs into the server configs'
`terraform.tfvars`.

## 2. `s3-bucket/` — Trivy Reports Bucket

Standalone bucket for pipeline scan reports.

- Bucket name: `trivy-reports-<8 random chars>`
- Versioning enabled
- Lifecycle: reports expire after 90 days, noncurrent versions after 30 days,
  incomplete multipart uploads aborted after 7 days

## 3. `tera4m-server-config1/` — Multi-Server CI/CD Stack

Deploys **three** `t3.large` Ubuntu 24.04 instances (via `aws_instance`
`for_each` over the `instances` variable):

| Instance | Purpose | Provisioning script |
|---|---|---|
| Jenkins | CI server (port 8082), Docker, gitleaks, hadolint, AWS CLI | `scripts/jenkins.sh` |
| Nexus | Artifact repository (Docker-based) | `scripts/nexus.sh` |
| Minikube | Kubernetes cluster + kubectl + Helm | `scripts/minikube.sh` |

Other resources:

- `sec_grp.tf` — security group allowing inbound ports `22, 465, 8080, 8081, 8082, 9000, 50000`
- `s3-bucket.tf` — `scan-reports-<16 random chars>` bucket with lifecycle rules
- `jenkins3-role.tf` — IAM role + instance profile granting Jenkins `s3:PutObject` on the scan bucket
- `scripts/user-data.tftpl` — cloud-init wrapper that runs each instance's script as the `ubuntu` user
- Outputs instance public IPs, SSH targets (`ubuntu@<ip>`), and service URLs

## 4. `tera4m-server-config2/` — Single-Server Jenkins Stack

One `t3.large` instance running everything on a single box:

- Jenkins (port changed to 8082), Docker, Minikube, kubectl, Helm, ArgoCD +
  argocd-image-updater, Trivy, Gitleaks, Hadolint, AWS CLI, openjdk
- All provisioning lives in `user-data.sh` (cloud-init); logs at
  `/var/log/user-data.log`
- `sec_grp.tf` — SSH restricted to `ssh_allowed_cidrs`; other ports open
- `s3-bucket.tf` — `trivy-reports-<8 random chars>` bucket (same lifecycle as `s3-bucket/`)
- `jenkins3-role.tf` — IAM role for S3 report uploads

## Deploy Order

```sh
# 1. Network (VPC) — note subnet_id / vpc_id outputs
cd Network
terraform init && terraform plan -out=tfplan && terraform apply tfplan

# 2. S3 reports bucket (standalone)
cd ../s3-bucket
terraform init && terraform plan -out=tfplan && terraform apply tfplan

# 3. Server instances — paste Network outputs into terraform.tfvars first
cd ../tera4m-server-config1   # or tera4m-server-config2
terraform init && terraform plan -out=tfplan && terraform apply tfplan
```

## Connecting to Instances

```sh
chmod 400 /home/cicero/AccessKey/key-pair.pem
ssh -i /home/cicero/AccessKey/key-pair.pem ubuntu@<instance-public-ip>
```

## Notes

- Each module uses provider `hashicorp/aws ~> 5.0`; `s3-bucket/` also uses
  `hashicorp/random`.
- Terraform state is stored locally (`terraform.tfstate`); remote state is not
  configured yet.
- `terraform.tfvars` in the server configs contains real VPC/subnet/key IDs —
  update them if the `Network` module is reapplied.
