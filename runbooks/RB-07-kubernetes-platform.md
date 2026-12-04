# RB-07 · Kubernetes platform baseline (Amazon EKS)

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 3 Runtime |
| **Owner** | Runtime workstream |
| **Duration** | 3–4 weeks |
| **Approvals** | Platform architecture, security |

## Prerequisites

- RB-01–RB-06 complete; network spokes for platform clusters; registry live; Terraform workspaces ready.

## Procedure

1. **Cluster per environment tier and region** (`plat-nonprod-use1`, `plat-prod-use1`, `plat-prod-usw2`) created with the
   `terraform-aws-modules/eks/aws` module (pin a current major version) in the Platform accounts:
   - private API endpoint (public disabled or restricted to CI runner CIDRs);
   - **access entries** authentication mode (`API`), cluster-admin only via the `PlatformAdmin` permission-set role;
   - secrets envelope encryption with a KMS CMK; control-plane logs (api, audit, authenticator) to CloudWatch → Splunk;
   - supported Kubernetes version, upgrades within 60 days of a new EKS release; extended support avoided.
2. **Compute:** Karpenter (or **EKS Auto Mode**) with Bottlerocket AMIs, NodePools per workload class (general, memory, GPU), spot
   for nonprod and stateless prod, consolidation enabled, disruption budgets; a small managed node group for system add-ons.
3. **Add-ons (EKS add-ons where available):** VPC CNI (prefix delegation, network policy enabled), CoreDNS, kube-proxy,
   EBS CSI, **EKS Pod Identity Agent**, AWS Load Balancer Controller, ExternalDNS, cert-manager, External Secrets Operator,
   metrics-server, Kyverno, Datadog Agent (or ADOT), CrowdStrike Falcon sensor, Falco, Argo CD (management cluster), KEDA.
4. **Security:** GuardDuty EKS Protection + Runtime Monitoring; Inspector for ECR; Security Hub EKS controls; Pod Security
   *restricted* enforced by Kyverno; default-deny NetworkPolicies per namespace; IMDSv2 hop limit 1 on nodes.

5. **Multi-tenancy:** namespaces per team and environment with ResourceQuota, LimitRange, RoleBindings to IdP groups,
   NetworkPolicy default-deny + allow-from-ingress, Argo CD AppProject restricting destinations and cluster-scoped resources.
6. **Kyverno policies** (enforce): verify image signature and attestations (identity from RB-06), require digests, allowed registries,
   PSS restricted, requests/limits, no `latest`, required labels (`app`, `team`, `cost-center`), disallow hostPath/privileged.
   Policy exceptions are PRs reviewed by security, time-boxed.
7. **Golden namespace template** applied by the onboarding golden path (portal repo).
8. **Conformance:** `kube-bench` / CIS checks from Security Hub and Wiz; quarterly upgrade rehearsal in nonprod.

## Verification

```bash
kubectl get nodes -o wide; kubectl get pods -A | grep -v Running
kubectl run t --image=nginx:latest --restart=Never   # must be denied (tag + signature policy)
kubectl auth can-i create clusterroles --as <developer> -n team-a   # no
```

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
