module "network" {
  count  = var.existing_vpc_id == null ? 1 : 0
  source = "./modules/network"

  name_prefix  = local.name_prefix
  cluster_name = local.cluster_name
  aws_region   = var.aws_region

  vpc_cidr             = var.vpc_cidr
  az_count             = var.az_count
  private_subnet_cidrs = var.private_subnet_cidrs

  enable_vpc_flow_logs        = var.enable_vpc_flow_logs
  vpc_flow_log_retention_days = var.vpc_flow_log_retention_days

  tags = local.default_tags
}

locals {
  vpc_id             = var.existing_vpc_id != null ? var.existing_vpc_id : module.network[0].vpc_id
  private_subnet_ids = length(var.existing_private_subnet_ids) > 0 ? var.existing_private_subnet_ids : module.network[0].private_subnet_ids
}

module "eks" {
  source = "./modules/eks"

  cluster_name = local.cluster_name
  aws_region   = var.aws_region

  vpc_id     = local.vpc_id
  subnet_ids = local.private_subnet_ids

  kubernetes_version   = var.kubernetes_version
  auto_mode_node_pools = var.auto_mode_node_pools

  enable_cluster_creator_admin_permissions = var.enable_cluster_creator_admin_permissions
  cluster_admin_principal_arns             = var.cluster_admin_principal_arns
  cluster_viewer_principal_arns            = var.cluster_viewer_principal_arns

  enabled_log_types          = var.enabled_log_types
  cluster_log_retention_days = var.cluster_log_retention_days

  deletion_protection = var.eks_deletion_protection
  enable_zonal_shift  = true

  tags = local.default_tags
}

module "internal_alb" {
  source = "./modules/internal-alb"

  name_prefix = local.name_prefix

  vpc_id     = local.vpc_id
  subnet_ids = local.private_subnet_ids

  alb_name                   = var.internal_alb_name
  listener_protocol          = var.internal_alb_listener_protocol
  listener_port              = var.internal_alb_listener_port
  certificate_arn            = var.internal_alb_certificate_arn
  ssl_policy                 = var.internal_alb_ssl_policy
  deletion_protection        = var.internal_alb_deletion_protection
  ingress_cidr_blocks        = var.internal_alb_ingress_cidr_blocks
  ingress_security_group_ids = var.internal_alb_ingress_security_group_ids

  tags = local.default_tags
}

module "argocd" {
  count  = var.enable_argocd ? 1 : 0
  source = "./modules/argocd"

  cluster_name    = module.eks.cluster_name
  capability_name = var.argocd_capability_name
  namespace       = var.argocd_namespace

  idc_instance_arn   = var.argocd_idc_instance_arn
  idc_region         = var.argocd_idc_region
  rbac_role_mappings = var.argocd_rbac_role_mappings

  vpce_ids                    = var.argocd_vpce_ids
  additional_role_policy_arns = var.argocd_additional_role_policy_arns

  tags = local.default_tags
}
