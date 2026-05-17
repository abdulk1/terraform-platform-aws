locals {
  name_prefix  = var.name_prefix
  cluster_name = "${local.name_prefix}-eks"

  default_tags = merge(
    {
      ManagedBy              = "Terraform"
      Owner                  = "platform"
      "eks:eks-cluster-name" = local.cluster_name
    },
    var.tags,
  )
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.default_tags
  }
}
