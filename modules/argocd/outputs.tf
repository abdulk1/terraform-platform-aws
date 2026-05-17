output "capability_arn" {
  description = "ARN of the EKS Argo CD capability."
  value       = aws_eks_capability.argocd.arn
}

output "capability_name" {
  description = "Name of the EKS Argo CD capability."
  value       = aws_eks_capability.argocd.capability_name
}

output "capability_version" {
  description = "Version of the deployed Argo CD capability."
  value       = aws_eks_capability.argocd.version
}

output "namespace" {
  description = "Namespace Argo CD CRDs are installed into."
  value       = var.namespace
}

output "role_arn" {
  description = "ARN of the IAM Capability Role assumed by the managed Argo CD service."
  value       = aws_iam_role.capability.arn
}

output "role_name" {
  description = "Name of the IAM Capability Role."
  value       = aws_iam_role.capability.name
}

output "server_url" {
  description = "URL of the Argo CD UI exposed by the managed capability."
  value       = aws_eks_capability.argocd.configuration[0].argo_cd[0].server_url
}
