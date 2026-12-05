terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }

  # Partial configuration — scripts/bootstrap-state.sh writes backend.hcl.
  # S3 native state locking (use_lockfile), no DynamoDB table.
  backend "s3" {}
}
