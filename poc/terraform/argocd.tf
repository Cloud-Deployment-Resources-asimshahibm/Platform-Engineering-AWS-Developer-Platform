# Argo CD bootstraps everything else from Git (app-of-apps). Terraform only installs it and the root app.
resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.4.0"
  values           = [file("${path.module}/argocd-values.yaml")]
  wait             = true
  timeout          = 900

  depends_on = [module.eks]
}

resource "helm_release" "root_app" {
  name      = "root-app"
  namespace = "argocd"
  chart     = "${path.module}/charts/root-app"

  values = [yamlencode({
    repoURL  = var.gitops_repo_url
    revision = var.gitops_revision
    cloud = {
      provider    = "aws"
      region      = var.region
      accountId   = data.aws_caller_identity.current.account_id
      clusterName = module.eks.cluster_name
      registry    = split("/", aws_ecr_repository.this["sample-api"].repository_url)[0]
      githubOrg   = var.github_org
    }
  })]

  depends_on = [helm_release.argocd, aws_eks_pod_identity_association.external_secrets]
}
