variable "cluster_name" {
  description = "EKS cluster the Argo CD capability is attached to."
  type        = string
}

variable "capability_name" {
  description = "Name of the EKS capability resource. Must be unique within the cluster."
  type        = string
  default     = "argocd"
}

variable "namespace" {
  description = "Kubernetes namespace Argo CD CRDs are scoped to inside the cluster. The capability installs CRDs here; Application/ApplicationSet resources go in this namespace."
  type        = string
  default     = "argocd"
}

variable "iam_role_name" {
  description = "Name of the IAM Capability Role created for Argo CD. The capability assumes this role at runtime."
  type        = string
  default     = null
}

variable "iam_role_path" {
  description = "IAM path for the Capability Role."
  type        = string
  default     = "/"
}

variable "iam_role_permissions_boundary" {
  description = "Optional permissions boundary ARN applied to the Capability Role."
  type        = string
  default     = null
}

variable "additional_role_policy_arns" {
  description = "Additional managed-policy ARNs attached to the Capability Role. Use to grant access to AWS Secrets Manager, CodeConnections, ECR for Helm/OCI charts, etc. The base role has no AWS permissions on its own."
  type        = list(string)
  default     = []
}

variable "additional_inline_role_policies" {
  description = "Optional inline IAM policy documents (JSON strings) attached to the Capability Role, keyed by policy name. Use for least-privilege grants the AWS managed policies do not cover."
  type        = map(string)
  default     = {}
}

variable "idc_instance_arn" {
  description = "AWS IAM Identity Center instance ARN. Argo CD requires Identity Center for authentication; local users are not supported by the managed capability."
  type        = string
}

variable "idc_region" {
  description = "Region of the IAM Identity Center instance. Omit when the IdC instance is in the same region as the cluster."
  type        = string
  default     = null
}

variable "rbac_role_mappings" {
  description = "Mappings from Argo CD RBAC roles to Identity Center principals. role must be ADMIN, EDITOR, or VIEWER; identity.type must be SSO_USER or SSO_GROUP."
  type = list(object({
    role = string
    identities = list(object({
      id   = string
      type = string
    }))
  }))
  default = []

  validation {
    condition     = alltrue([for m in var.rbac_role_mappings : contains(["ADMIN", "EDITOR", "VIEWER"], m.role)])
    error_message = "rbac_role_mappings[*].role must be one of ADMIN, EDITOR, VIEWER."
  }

  validation {
    condition = alltrue([
      for m in var.rbac_role_mappings :
      alltrue([for i in m.identities : contains(["SSO_USER", "SSO_GROUP"], i.type)])
    ])
    error_message = "rbac_role_mappings[*].identities[*].type must be one of SSO_USER, SSO_GROUP."
  }
}

variable "vpce_ids" {
  description = "VPC Endpoint IDs to use for private network access to the Argo CD UI. Leave empty to use the default AWS-managed reachability."
  type        = list(string)
  default     = []
}

variable "delete_propagation_policy" {
  description = "Delete propagation policy. Only RETAIN is currently supported by the API — Argo CD resources in the cluster are kept when the capability is removed."
  type        = string
  default     = "RETAIN"

  validation {
    condition     = contains(["RETAIN"], var.delete_propagation_policy)
    error_message = "delete_propagation_policy must be RETAIN."
  }
}

variable "tags" {
  description = "Tags applied to AWS resources created by this module."
  type        = map(string)
  default     = {}
}
