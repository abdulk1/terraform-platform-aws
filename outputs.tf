output "vpc_id" {
  description = "VPC ID (existing one when existing_vpc_id is set, otherwise the one provisioned by the network module)."
  value       = local.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs used by EKS Auto Mode nodes and the internal ALB."
  value       = local.private_subnet_ids
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_arn" {
  description = "EKS cluster ARN."
  value       = module.eks.cluster_arn
}

output "cluster_endpoint" {
  description = "EKS cluster API endpoint (private)."
  value       = module.eks.cluster_endpoint
  sensitive   = true
}

output "configure_kubectl" {
  description = "Command to configure kubectl for this cluster."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "oidc_provider_arn" {
  description = "OIDC provider ARN for IRSA-based workloads."
  value       = module.eks.oidc_provider_arn
}

output "node_iam_role_arn" {
  description = "EKS Auto Mode node IAM role ARN."
  value       = module.eks.node_iam_role_arn
}

output "internal_alb_arn" {
  description = "Internal ALB ARN."
  value       = module.internal_alb.alb_arn
}

output "internal_alb_dns_name" {
  description = "Internal ALB DNS name. Point a private Route 53 alias at this for Argo CD and other internal services."
  value       = module.internal_alb.alb_dns_name
}

output "internal_alb_zone_id" {
  description = "Internal ALB Route 53 zone ID for alias records."
  value       = module.internal_alb.alb_zone_id
}

output "internal_alb_listener_arn" {
  description = "Internal ALB default listener ARN. Workloads attach to this via Kubernetes TargetGroupBinding."
  value       = module.internal_alb.listener_arn
}

output "internal_alb_security_group_id" {
  description = "Internal ALB security group ID. Grant in-VPC consumers ingress via this group."
  value       = module.internal_alb.security_group_id
}

output "argocd_capability_arn" {
  description = "ARN of the EKS Argo CD capability. Null when enable_argocd is false."
  value       = try(module.argocd[0].capability_arn, null)
}

output "argocd_namespace" {
  description = "Namespace Argo CD CRDs are installed into. Null when enable_argocd is false."
  value       = try(module.argocd[0].namespace, null)
}

output "argocd_server_url" {
  description = "URL of the AWS-hosted Argo CD UI. Null when enable_argocd is false."
  value       = try(module.argocd[0].server_url, null)
}

output "argocd_role_arn" {
  description = "ARN of the IAM Capability Role assumed by managed Argo CD. Null when enable_argocd is false."
  value       = try(module.argocd[0].role_arn, null)
}
