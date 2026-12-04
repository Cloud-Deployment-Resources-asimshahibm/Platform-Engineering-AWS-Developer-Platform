terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

variable "github_org" { type = string }
variable "repo" { type = string }
variable "environment" { type = string }   # GitHub Environment name, e.g. prod

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"   # created once per account by the baseline
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"   # exact repo + environment, never a wildcard on the org
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_org}/${var.repo}:environment:${var.environment}"]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name                 = "gha-${var.repo}-${var.environment}"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
  permissions_boundary = "arn:aws:iam::${data.aws_caller_identity.this.account_id}:policy/platform-workload-boundary"
}

data "aws_caller_identity" "this" {}

# Least privilege: push images to this service's ECR repository only.
resource "aws_iam_role_policy" "ecr_push" {
  role = aws_iam_role.deploy.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken"], Resource = "*" },
      { Effect = "Allow", Action = ["ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload", "ecr:PutImage", "ecr:BatchGetImage"],
        Resource = "arn:aws:ecr:*:${data.aws_caller_identity.this.account_id}:repository/${var.repo}" }
    ]
  })
}

output "role_arn" { value = aws_iam_role.deploy.arn }
