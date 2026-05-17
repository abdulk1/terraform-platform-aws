locals {
  iam_role_name = coalesce(var.iam_role_name, "${var.cluster_name}-argocd-capability")

  # Rendered with jsonencode so the policy bytes match the AWS-documented
  # capability trust policy exactly. aws_iam_policy_document emits an empty
  # "Sid": "" field, which the EKS create-capability validator rejects with
  # "invalid trust policy: must include AssumeRole and TagSession".
  trust_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "capabilities.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession",
        ]
      },
    ]
  })
}

resource "aws_iam_role" "capability" {
  name                 = local.iam_role_name
  path                 = var.iam_role_path
  permissions_boundary = var.iam_role_permissions_boundary

  assume_role_policy = local.trust_policy

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = toset(var.additional_role_policy_arns)

  role       = aws_iam_role.capability.name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "inline" {
  for_each = var.additional_inline_role_policies

  name   = each.key
  role   = aws_iam_role.capability.id
  policy = each.value
}

resource "aws_eks_capability" "argocd" {
  cluster_name              = var.cluster_name
  capability_name           = var.capability_name
  type                      = "ARGOCD"
  role_arn                  = aws_iam_role.capability.arn
  delete_propagation_policy = var.delete_propagation_policy

  configuration {
    argo_cd {
      namespace = var.namespace

      aws_idc {
        idc_instance_arn = var.idc_instance_arn
        idc_region       = var.idc_region
      }

      dynamic "network_access" {
        for_each = length(var.vpce_ids) == 0 ? [] : [var.vpce_ids]

        content {
          vpce_ids = network_access.value
        }
      }

      dynamic "rbac_role_mapping" {
        for_each = var.rbac_role_mappings

        content {
          role = rbac_role_mapping.value.role

          dynamic "identity" {
            for_each = rbac_role_mapping.value.identities

            content {
              id   = identity.value.id
              type = identity.value.type
            }
          }
        }
      }
    }
  }

  tags = var.tags

  # The capability service assumes the role at create time; make sure inline
  # policies and managed-policy attachments are in place first so the first
  # reconciliation has the permissions it needs.
  depends_on = [
    aws_iam_role_policy.inline,
    aws_iam_role_policy_attachment.managed,
  ]
}
