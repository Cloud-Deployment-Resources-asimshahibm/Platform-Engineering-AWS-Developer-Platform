# RB-13 · FinOps: tagging, cost allocation, budgets and showback

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 5 Scale |
| **Owner** | FinOps analyst + platform |
| **Duration** | 2 weeks |
| **Approvals** | Finance |

## Prerequisites

- Tagging standard enforced (RB-01); billing access for the FinOps team.

## Procedure

1. **Tag policy:** required tags `cost-center`, `app-id`, `owner`, `env`, `data-class` enforced by Service control policies and
   Terraform policy; Kubernetes labels mirrored (EKS split cost allocation data + OpenCost for namespace-level costs).
2. **Data:** AWS Cost Explorer, CUR 2.0 via Data Exports, AWS Budgets, Cost Anomaly Detection, EKS split cost allocation data. Export to a FinOps data store (CUR 2.0 to S3 + Athena), FOCUS format for multi-cloud.
3. **Budgets** per AWS account, team and product with alerts at 50/80/100 % (forecast) to owners and Slack/Teams; anomaly detection alerts.
4. **Showback / chargeback:** monthly report per cost centre; shared platform costs allocated by usage (CPU/memory requests, log ingest).
5. **Optimisation:** rightsizing (Karpenter/NAP consolidation, request recommendations from Datadog/Kubecost), commitments
   (Savings Plans / Reserved Instances) managed centrally, spot for nonprod, schedules to stop nonprod at night.
6. **Unit economics:** cost per transaction / per customer for tier-1 services on the service dashboard.

## Verification

- ≥ 98 % of spend carries `cost-center` and `app-id`; untagged spend report reviewed weekly.
- Each team sees its own cost in the portal (OpenCost / cost plugin) and receives budget alerts.

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
