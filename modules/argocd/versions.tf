terraform {
  required_version = ">= 1.5.7"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # aws_eks_capability is available in 6.x.
      version = ">= 6.40, < 7.0"
    }
  }
}
