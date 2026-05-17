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
- An **internal Application Load Balancer** in front of the cluster, with a default `404 fixed-response` listener. Workloads attach to it via Kubernetes `TargetGroupBinding` so the ALB stays stable across pod churn. (Argo CD itself does not use this — it runs in AWS's control plane via the EKS managed capability and has its own URL.)
- (Opt-in) The **EKS managed Argo CD capability** — AWS-hosted Argo CD with CRDs installed into the cluster, Identity Center auth, and an AWS-provided UI URL. No worker-node footprint.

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
│   ├── internal-alb/    # internal ALB + default 404 listener + security group
│   └── argocd/          # EKS managed Argo CD capability (IAM Capability Role + aws_eks_capability)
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

Outputs to wire into other internal-service installations:

- `internal_alb_listener_arn` — `TargetGroupBinding` resources reference this.
- `internal_alb_security_group_id` — grant pod security groups ingress here.
- `internal_alb_dns_name` / `internal_alb_zone_id` — for private Route 53 alias records.

## Argo CD capability

Uses the **EKS managed Argo CD capability** (`aws_eks_capability` with
`type = ARGOCD`). AWS runs Argo CD in its own control plane and installs the
CRDs into the cluster — no controllers, no Helm release, no pods on worker
nodes. The UI is exposed via an AWS-hosted URL (`argocd_server_url`); the
internal ALB is not in the Argo CD data path.

Opt-in. Enable in `terraform.tfvars`:

```hcl
enable_argocd           = true
argocd_capability_name  = "argocd"
argocd_namespace        = "argocd"
argocd_idc_instance_arn = "arn:aws:sso:::instance/ssoins-..."
argocd_idc_region       = null  # same region as the cluster

argocd_rbac_role_mappings = [
  {
    role = "ADMIN"
    identities = [
      { id = "<idc-group-id>", type = "SSO_GROUP" },
    ]
  },
]
```

What gets created:

- An IAM **Capability Role** trusted by `capabilities.eks.amazonaws.com` (`sts:AssumeRole` + `sts:TagSession`).
  Base role has no AWS permissions; attach more via `argocd_additional_role_policy_arns` for
  Secrets Manager / CodeConnections / ECR integrations.
- The `aws_eks_capability` resource of type `ARGOCD`, wired to AWS Identity Center for auth and
  RBAC mapping. EKS installs the Argo CD CRDs into the configured namespace and an access entry
  for the Capability Role.

Prereqs:

- **AWS Identity Center** must already be configured in the account (the managed capability does
  not support local users). At least one group or user ID must be passed via
  `argocd_rbac_role_mappings`.
- The cluster must run a Kubernetes version supported by the capability (all versions in
  standard and extended support qualify).
- For private network access, pass `argocd_vpce_ids`. Otherwise the AWS-managed default
  reachability is used.

After apply, fetch the UI URL:

```sh
terraform output argocd_server_url
```

Sign in with the Identity Center user / group mapped to `ADMIN`, register target clusters
(`argocd cluster add ...`), and start creating `Application` resources in the `argocd`
namespace. The capability resource itself takes some time to move from `CREATING` to
`ACTIVE` after `terraform apply` returns — Argo CD CRDs are not usable until then.

Delete policy is `RETAIN`: removing the capability leaves Argo CD CRs and access entries
in the cluster. Clean them up manually if you are tearing the platform down for good.

