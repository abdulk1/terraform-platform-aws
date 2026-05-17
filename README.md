# Platform AWS Terraform

Terraform stack owned by the platform engineering team. Provisions the shared
AWS foundation that internal services (Argo CD first) sit on top of.

## What it creates

- A private VPC across 3 AZs (no NAT gateway, no internet gateway, no public subnets).
- VPC interface endpoints and an S3 gateway endpoint for the AWS services EKS Auto Mode needs.
- An EKS cluster with **Auto Mode** compute, block storage, and load balancing enabled. Private API endpoint only.
- Built-in `system` and `general-purpose` node pools.
- Pod Identity Agent (bundled with Auto Mode), GuardDuty runtime monitoring agent, and the Secrets Store CSI driver provider.
- KMS-backed secret encryption, EKS control plane logs, and VPC flow logs.
- An **internal Application Load Balancer** in front of the cluster, with a default `404 fixed-response` listener. Workloads attach to it via Kubernetes `TargetGroupBinding` so the ALB stays stable across pod churn — this is what Argo CD will sit behind.

## Single environment

This is a platform-team stack, not an app stack — there is one environment.
Everything lives at the repository root. No `environments/` split.

## Layout

```
.
├── main.tf              # network + eks + internal-alb module calls
├── variables.tf
├── outputs.tf
├── providers.tf
├── versions.tf
├── terraform.tfvars     # the values for this stack
├── backend.tf.example   # copy to backend.tf and fill in the state bucket
├── modules/
│   ├── network/         # VPC, private subnets, VPC endpoints, flow logs
│   ├── eks/             # EKS Auto Mode cluster, KMS, access entries, add-ons
│   └── internal-alb/    # internal ALB + default 404 listener + security group
└── .gitignore
```

## Bootstrap

1. Create an S3 bucket for remote state (one-time, out of band).
2. Copy `backend.tf.example` to `backend.tf` and fill in the bucket name.
3. Initialize and apply:

   ```sh
   terraform init
   terraform plan
   terraform apply
   ```

4. Configure `kubectl`:

   ```sh
   aws eks update-kubeconfig --region us-east-1 --name platform-eks
   ```

   The API endpoint is private — run from a host inside the VPC (bastion, VPN, or VPC-attached workstation).

## Using an existing VPC

By default the stack provisions its own VPC, private subnets, VPC endpoints, and flow logs (the `network` module). To skip that and drop the cluster + ALB into an existing VPC, set both of these in `terraform.tfvars`:

```hcl
existing_vpc_id             = "vpc-0123456789abcdef0"
existing_private_subnet_ids = ["subnet-aaa", "subnet-bbb", "subnet-ccc"]
```

When `existing_vpc_id` is set the `network` module is skipped entirely — no VPC, subnets, endpoints, or flow logs are created. The existing subnets must:

- cover at least **2 AZs** (3 recommended for EKS).
- be tagged `kubernetes.io/role/internal-elb = 1` so the AWS Load Balancer Controller (bundled with Auto Mode) can discover them for the internal ALB.
- have network reachability to the AWS service APIs Auto Mode needs (EC2, ECR, STS, CloudWatch Logs, EKS, S3, etc.) — either through a NAT gateway or VPC endpoints. The cluster's API endpoint is private-only.

## Internal ALB

Defaults to **HTTP on port 80** so the ALB stands up without an ACM certificate. When a cert is available, switch in `terraform.tfvars`:

```hcl
internal_alb_listener_protocol = "HTTPS"
internal_alb_listener_port     = 443
internal_alb_certificate_arn   = "arn:aws:acm:us-east-1:...:certificate/..."
```

The ALB is **internal** — no public DNS resolution from the internet. Reach it through a private Route 53 alias, VPN, or VPC peering.

Outputs to wire into Argo CD installation (when ready):

- `internal_alb_listener_arn` — `TargetGroupBinding` resources reference this.
- `internal_alb_security_group_id` — grant pod security groups ingress here.
- `internal_alb_dns_name` / `internal_alb_zone_id` — for private Route 53 alias records.

