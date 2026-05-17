name_prefix = "hive-platform"
aws_region  = "us-east-2"

# Network: by default this stack provisions its own VPC, private subnets, VPC
# endpoints, and flow logs. To use an existing VPC instead, set both of these
# (the network module is then skipped):
#   existing_vpc_id             = "vpc-0123456789abcdef0"
#   existing_private_subnet_ids = ["subnet-aaa", "subnet-bbb", "subnet-ccc"]
#
# Existing subnets must:
#   - cover at least 2 AZs (3 recommended)
#   - be tagged kubernetes.io/role/internal-elb = 1 for the ALB controller
#   - have egress to AWS service endpoints (NAT, or interface/gateway endpoints)
#
# vpc_cidr / az_count / private_subnet_cidrs are ignored when existing_vpc_id is set.
vpc_cidr = "10.20.0.0/16"
az_count = 3

kubernetes_version   = "1.35"
auto_mode_node_pools = ["system", "general-purpose"]

# Bootstrap admin via the Terraform caller. Add explicit principals (CI role,
# platform-team SSO role) and flip the bootstrap flag off once they are in.
enable_cluster_creator_admin_permissions = true
cluster_admin_principal_arns             = []
cluster_viewer_principal_arns            = []

cluster_log_retention_days  = 90
enable_vpc_flow_logs        = true
vpc_flow_log_retention_days = 90

eks_deletion_protection = true

# Internal ALB that fronts EKS workloads (Argo CD itself does NOT use this —
# the managed capability provides its own UI URL). Defaults to HTTP/80 so it
# stands up without an ACM cert prerequisite.
# Switch to HTTPS once a cert is in ACM:
#   internal_alb_listener_protocol = "HTTPS"
#   internal_alb_listener_port     = 443
#   internal_alb_certificate_arn   = "arn:aws:acm:us-east-1:...:certificate/..."
internal_alb_listener_protocol   = "HTTP"
internal_alb_listener_port       = 80
internal_alb_certificate_arn     = null
internal_alb_deletion_protection = true

# EKS managed Argo CD capability. AWS runs Argo CD in its control plane and
# installs CRDs into the cluster — there is nothing to schedule on worker
# nodes. Authentication is AWS Identity Center only (no local users).
#
# To enable, set both argocd_idc_instance_arn and at least one
# argocd_rbac_role_mappings entry, then flip enable_argocd to true.
enable_argocd             = false
argocd_capability_name    = "argocd"
argocd_namespace          = "argocd"
argocd_idc_instance_arn   = null
argocd_idc_region         = null
argocd_rbac_role_mappings = []
# Example:
# argocd_rbac_role_mappings = [
#   {
#     role = "ADMIN"
#     identities = [
#       { id = "<idc-group-id>", type = "SSO_GROUP" },
#     ]
#   },
# ]

tags = {
  CostCenter = "platform"
  Team       = "platform-engineering"
}
