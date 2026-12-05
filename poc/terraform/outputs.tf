output "region" {
  value = var.region
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "registry" {
  value = split("/", aws_ecr_repository.this["sample-api"].repository_url)[0]
}

output "github_actions_variables" {
  description = "Set these as repository variables (Settings → Secrets and variables → Actions → Variables) and create an Environment named poc."
  value = {
    POC_AWS_REGION  = var.region
    POC_CI_ROLE_ARN = aws_iam_role.ci.arn
    POC_REGISTRY    = split("/", aws_ecr_repository.this["sample-api"].repository_url)[0]
  }
}
