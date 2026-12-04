# High-Level Design — AWS Developer Platform

## 1. Context and goals

| Goal | Design response |
|---|---|
| Ship safely and fast | Paved CI/CD with built-in security gates, GitOps, progressive delivery |
| Self-service without tickets | Golden paths in a portal, Terraform modules, policy-as-code instead of manual review |
| Secure by default | Preventive guardrails (Service control policies), zero standing privilege, signed supply chain |
| Operable | SLOs, unified telemetry, on-call, ITSM integration, runbooks |
| Cost-aware | Tagging, showback, budgets, autoscaling, rightsizing |
| Resilient | Multi-AZ by default, cross-region DR for tier-1 services, tested restores |

Non-functional targets: platform API/portal availability 99.9 %; tier-1 workload RTO 4 h / RPO 15 min; tier-2 RTO 24 h / RPO 4 h;
audit log retention 1 year hot + 7 years archive (adjust to regulatory needs).

## 2. Capability map (reference architecture planes)

![Architecture](../diagrams/dp-architecture.png)

| Plane | Capabilities | Primary tools |
|---|---|---|
| Developer control plane | Portal, service catalog, templates, docs, IDE, planning | Backstage, GitHub, Jira, Confluence, Copilot |
| Integration & delivery | CI, artifact management, IaC, CD, testing | GitHub Actions, JFrog Artifactory, Amazon ECR, HCP Terraform, Argo CD, Argo Rollouts |
| Resource | Compute, data, storage, networking | Amazon EKS, Amazon Aurora PostgreSQL, Amazon S3, CloudFront + AWS WAF + ALB |
| Security | Identity, secrets, policy, scanning, detection | Okta → IAM Identity Center, HashiCorp Vault, AWS Secrets Manager, Kyverno, OPA, Security Hub · GuardDuty · Inspector · Wiz, CrowdStrike, Splunk Enterprise Security |
| Observability & operations | Telemetry, SLOs, alerting, ITSM | Datadog, OpenTelemetry, Amazon CloudWatch, PagerDuty, ServiceNow |

## 3. Landing zone

![Landing zone](../diagrams/dp-landing-zone.png)

- **Structure:** AWS Organizations + AWS Control Tower (landing zone, OUs, controls). Layout: Management, Log Archive, Audit (Security Tooling), Network, Shared Services, Platform, Sandbox, Workloads (per product × env).
- **Guardrails:** Service control policies (SCPs), resource control policies (RCPs) and Control Tower controls. Mandatory: deny disabling audit logging and threat detection, deny non-approved regions,
  deny public storage, require encryption, require tags (`cost-center`, `owner`, `env`, `data-class`, `app-id`).
- **Account / AWS account vending:** requested in the portal, created by Terraform (Account Factory for Terraform (AFT)),
  baseline applied automatically: logging, threat detection, network attachment, budgets, IAM roles.
- **Audit:** Organization CloudTrail (all regions, log-file validation) + AWS Config aggregator + Security Lake in a Log Archive account.

## 4. Identity and access

- Workforce identity: Okta (workforce IdP) federated to AWS IAM Identity Center (SAML 2.0 + SCIM). MFA (phishing-resistant: FIDO2 / passkeys for admins), Conditional Access / device trust.
- Human access to cloud: IAM Identity Center; no long-lived IAM users or keys. Privileged access: IAM Identity Center permission sets with time-bound assignments (Okta access requests / TEAM); break-glass accounts in a sealed process.
- Kubernetes: EKS access entries (API authentication mode) mapped to IAM Identity Center permission-set roles.
- Workloads: EKS Pod Identity (IAM roles for pods, no static keys).
- CI/CD: GitHub OIDC → IAM role per repository/environment (sub-claim condition); HCP Terraform dynamic provider credentials.
- Joiner/mover/leaver driven from HR (Workday) through the IdP with SCIM to GitHub, Atlassian, Datadog, PagerDuty, ServiceNow.

## 5. Network

- Transit Gateway hub-and-spoke, centralised inspection VPC with AWS Network Firewall, Route 53 Resolver, VPC endpoints (PrivateLink).
- Ingress: Amazon CloudFront + AWS WAF + Application Load Balancer (AWS Load Balancer Controller). TLS 1.2+ everywhere, certificates automated.
- DNS: Amazon Route 53 (public + private hosted zones, Resolver rules).
- Private access to PaaS through PrivateLink; no public data-plane endpoints for databases, registries, secrets or storage.
- Egress: all internet egress inspected (FQDN allow-lists for build agents and clusters).
- On-premises: AWS Direct Connect with VPN backup.

## 6. Runtime

| Workload type | Platform | Notes |
|---|---|---|
| Containerised services (default) | Amazon Elastic Kubernetes Service (EKS) | Karpenter (or EKS Auto Mode) with Bottlerocket nodes; multi-AZ; Kyverno; Argo CD; service mesh optional (Istio ambient) |
| Event / batch | Kubernetes jobs, Argo Workflows; managed queues | KEDA for event-driven scaling |
| Serverless (selected) | AWS Lambda | Same CI gates and signing |
| Data | Amazon Aurora PostgreSQL, Amazon S3 | CMK encryption, private endpoints, PITR, cross-region replicas for tier 1 |

Cluster topology: one cluster per environment tier and region (`nonprod`, `prod`), namespaces per team with quotas,
NetworkPolicy default-deny and team-scoped Argo CD projects. Dedicated clusters only for hard isolation (PCI scope, regulated data).

## 7. Environments and promotion

`dev` (auto-deploy on merge) → `test` (integration, DAST) → `staging` (prod-like, performance) → `prod` (change-controlled,
canary). The same image digest is promoted; configuration differs only in environment overlays.

## 8. Tenancy

A tenant (product team) gets: Git org team and repositories, AWS accounts per environment (vended), namespaces and quotas,
Argo CD project, Vault / secret paths, Datadog team and monitors, PagerDuty service, ServiceNow assignment group and CMDB
service, budget and cost tags. All tenancy is declared as code and created by the onboarding golden path.

## 9. Observability

OpenTelemetry everywhere; Datadog as the primary backend; Amazon CloudWatch, Amazon Managed Service for Prometheus, Amazon Managed Grafana, AWS X-Ray for cloud-native signals; Splunk for security
and long-term log analytics. Standard dashboards and SLO templates per golden path.

## 10. Disaster recovery

| Tier | Strategy | RTO / RPO |
|---|---|---|
| Tier 1 | Warm standby in the paired region (us-east-1 (primary) / us-west-2 (DR)); data replicated; GitOps re-creates workloads | 4 h / 15 min |
| Tier 2 | Backup and restore to the DR region | 24 h / 4 h |
| Tier 3 | Backup and restore | 72 h / 24 h |

Backups: AWS Backup (organization backup policies, cross-region and cross-account copies, Vault Lock) + Velero for Kubernetes objects. Restores are tested quarterly (RB-14).

## 11. Key decisions (ADRs)

| ADR | Decision | Alternatives considered |
|---|---|---|
| 001 | GitHub Enterprise Cloud for code and CI | GitLab, AWS CodePipeline/CodeBuild (for AWS-native teams) |
| 002 | HCP Terraform for IaC runs and policy | Terraform OSS + Atlantis, Spacelift, Env0 |
| 003 | Amazon EKS as the default runtime | ECS (simpler, AWS-only) |
| 004 | Argo CD for GitOps | Flux |
| 005 | Datadog for observability | Dynatrace, New Relic, Grafana stack |
| 006 | Wiz + Security Hub for cloud security posture | Prisma Cloud, Orca |
| 007 | Backstage for the portal | Port, Cortex, Spotify Portal (managed Backstage) |
