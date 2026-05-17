variable "name_prefix" {
  description = "Resource name prefix shared across the platform stack."
  type        = string
  default     = "platform"
}

variable "aws_region" {
  description = "AWS region for the platform stack."
  type        = string
}

variable "existing_vpc_id" {
  description = "Use an existing VPC instead of provisioning one. When set, existing_private_subnet_ids must also be set and the network module is skipped (no VPC, subnets, endpoints, or flow logs are created)."
  type        = string
  default     = null
}

variable "existing_private_subnet_ids" {
  description = "Private subnet IDs in existing_vpc_id used by EKS Auto Mode nodes and the internal ALB. Must cover at least two AZs. The subnets need the tag kubernetes.io/role/internal-elb = 1 for the ALB controller to discover them."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.existing_private_subnet_ids) == 0 || length(var.existing_private_subnet_ids) >= 2
    error_message = "existing_private_subnet_ids must contain at least two subnets across distinct AZs."
  }

  validation {
    condition     = (var.existing_vpc_id == null) == (length(var.existing_private_subnet_ids) == 0)
    error_message = "existing_vpc_id and existing_private_subnet_ids must be set together (both empty to create a new VPC, both populated to use an existing one)."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the platform VPC. A /16 is recommended for EKS growth. Ignored when existing_vpc_id is set."
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to use. Ignored when existing_vpc_id is set."
  type        = number
  default     = 3
}

variable "private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs. Leave empty to derive /20 subnets from vpc_cidr. Ignored when existing_vpc_id is set."
  type        = list(string)
  default     = []
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version."
  type        = string
  default     = "1.35"
}

variable "auto_mode_node_pools" {
  description = "Built-in EKS Auto Mode node pools to enable."
  type        = list(string)
  default     = ["system", "general-purpose"]
}

variable "enable_cluster_creator_admin_permissions" {
  description = "Grant the Terraform caller cluster admin through an EKS access entry."
  type        = bool
  default     = true
}

variable "cluster_admin_principal_arns" {
  description = "IAM principal ARNs to grant AmazonEKSClusterAdminPolicy on the cluster."
  type        = list(string)
  default     = []
}

variable "cluster_viewer_principal_arns" {
  description = "IAM principal ARNs to grant AmazonEKSViewPolicy on the cluster."
  type        = list(string)
  default     = []
}

variable "enabled_log_types" {
  description = "EKS control plane log types to enable."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_days" {
  description = "CloudWatch retention in days for EKS control plane logs."
  type        = number
  default     = 90
}

variable "enable_vpc_flow_logs" {
  description = "Whether to send VPC flow logs to CloudWatch Logs."
  type        = bool
  default     = true
}

variable "vpc_flow_log_retention_days" {
  description = "CloudWatch retention in days for VPC flow logs."
  type        = number
  default     = 90
}

variable "eks_deletion_protection" {
  description = "Whether to enable EKS deletion protection."
  type        = bool
  default     = true
}

variable "internal_alb_name" {
  description = "Optional explicit internal ALB name. Defaults to name_prefix-internal."
  type        = string
  default     = null
}

variable "internal_alb_listener_protocol" {
  description = "Listener protocol for the internal ALB. HTTPS requires internal_alb_certificate_arn."
  type        = string
  default     = "HTTP"
}

variable "internal_alb_listener_port" {
  description = "Listener port for the internal ALB."
  type        = number
  default     = 80
}

variable "internal_alb_certificate_arn" {
  description = "ACM certificate ARN for the internal ALB HTTPS listener. Required when internal_alb_listener_protocol is HTTPS."
  type        = string
  default     = null
}

variable "internal_alb_ssl_policy" {
  description = "SSL policy for the internal ALB HTTPS listener."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "internal_alb_deletion_protection" {
  description = "Whether to enable deletion protection on the internal ALB."
  type        = bool
  default     = true
}

variable "internal_alb_ingress_cidr_blocks" {
  description = "CIDR blocks allowed direct ingress to the internal ALB listener. Leave empty when only in-VPC consumers attach via security groups."
  type        = list(string)
  default     = []
}

variable "internal_alb_ingress_security_group_ids" {
  description = "Security group IDs granted ingress to the internal ALB listener."
  type        = list(string)
  default     = []
}

variable "enable_argocd" {
  description = "Whether to enable the EKS managed Argo CD capability. AWS runs Argo CD in its control plane and installs CRDs into the cluster; nothing about Argo CD itself runs on worker nodes."
  type        = bool
  default     = false
}

variable "argocd_capability_name" {
  description = "Name of the EKS Argo CD capability resource. Must be unique within the cluster."
  type        = string
  default     = "argocd"
}

variable "argocd_namespace" {
  description = "Kubernetes namespace the Argo CD capability installs its CRDs and Application/ApplicationSet resources into."
  type        = string
  default     = "argocd"
}

variable "argocd_idc_instance_arn" {
  description = "AWS IAM Identity Center instance ARN. Required when enable_argocd is true — the managed Argo CD capability only authenticates against Identity Center."
  type        = string
  default     = null

  validation {
    condition     = !var.enable_argocd || (var.argocd_idc_instance_arn != null && length(var.argocd_idc_instance_arn) > 0)
    error_message = "argocd_idc_instance_arn must be set when enable_argocd is true."
  }
}

variable "argocd_idc_region" {
  description = "Region of the IAM Identity Center instance. Omit when IdC lives in the same region as the cluster."
  type        = string
  default     = null
}

variable "argocd_rbac_role_mappings" {
  description = "Mappings from Argo CD RBAC roles to Identity Center principals. role must be ADMIN, EDITOR, or VIEWER; identity.type must be SSO_USER or SSO_GROUP."
  type = list(object({
    role = string
    identities = list(object({
      id   = string
      type = string
    }))
  }))
  default = []
}

variable "argocd_vpce_ids" {
  description = "VPC Endpoint IDs to use for private network access to the Argo CD UI. Leave empty to use the default AWS-managed reachability."
  type        = list(string)
  default     = []
}

variable "argocd_additional_role_policy_arns" {
  description = "Additional managed-policy ARNs attached to the Argo CD Capability Role. Use to grant Secrets Manager / CodeConnections / ECR access for repository integrations."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags applied to all supported resources."
  type        = map(string)
  default     = {}
}
