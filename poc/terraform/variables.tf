variable "region" {
  description = "AWS region for the POC."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "plat-poc"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version (one minor at a time when upgrading)."
  type        = string
  default     = "1.35"
}

variable "vpc_cidr" {
  type    = string
  default = "10.42.0.0/16"
}

variable "api_allowed_cidrs" {
  description = "CIDRs allowed to reach the public EKS API endpoint (your office / VPN egress). Never 0.0.0.0/0."
  type        = list(string)

  validation {
    condition     = length(var.api_allowed_cidrs) > 0 && !contains(var.api_allowed_cidrs, "0.0.0.0/0")
    error_message = "Set api_allowed_cidrs to your own egress CIDR(s); 0.0.0.0/0 is not allowed."
  }
}

variable "admin_principal_arns" {
  description = "IAM role ARNs (e.g. IAM Identity Center PlatformAdmin permission-set roles) granted cluster-admin via EKS access entries."
  type        = list(string)
  default     = []
}

variable "github_org" {
  type    = string
  default = "Cloud-Deployment-Resources-asimshahibm"
}

variable "github_repos" {
  description = "Repositories whose main-branch workflows may push images (OIDC subject is restricted to these)."
  type        = list(string)
  default     = ["Platform-Engineering-AWS-Developer-Platform", "Platform-Engineering-AWS-Self-Service-Portal"]
}

variable "gitops_repo_url" {
  description = "Git repository Argo CD syncs the platform from."
  type        = string
  default     = "https://github.com/Cloud-Deployment-Resources-asimshahibm/Platform-Engineering-AWS-Developer-Platform.git"
}

variable "gitops_revision" {
  type    = string
  default = "main"
}

variable "create_github_oidc_provider" {
  description = "Set false if the account already has the token.actions.githubusercontent.com OIDC provider."
  type        = bool
  default     = true
}
