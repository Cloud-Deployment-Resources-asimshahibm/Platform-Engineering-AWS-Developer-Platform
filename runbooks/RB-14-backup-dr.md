# RB-14 · Backup and disaster recovery

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 5 Scale |
| **Owner** | SRE + cloud foundation |
| **Duration** | 2–3 weeks (+ quarterly tests) |
| **Approvals** | Business continuity manager |

## Prerequisites

- Service tiers assigned; RTO/RPO agreed with business owners.

## Procedure

1. **Backups:** AWS Backup (organization backup policies, cross-region and cross-account copies, Vault Lock) + Velero for Kubernetes objects. Policies by tier tag; immutable / locked vaults; backups copied to a separate AWS account and region;
   access to delete backups requires break-glass.
2. **Data services:** Amazon Aurora PostgreSQL with PITR and cross-region read replica / geo-redundant backup for tier 1; Amazon S3 versioning + replication.
3. **Kubernetes:** clusters are cattle — recreated from Terraform + Argo CD in the DR region; Velero (or AWS Backup for EKS) for
   persistent volumes and namespaced objects not in Git.
4. **DR region readiness** (us-east-1 (primary) / us-west-2 (DR)): network, registry replication, secrets replication, DNS failover records
   (Amazon Route 53 health checks / Route 53 ARC), runbook per service.
5. **Tests:** quarterly restore test per tier-1 service; annual regional failover game day; results and gaps recorded.

## DR invocation (summary)

1. Incident commander declares DR (major incident in ServiceNow).
2. Scale up DR cluster capacity (NodePools), promote database replicas, switch DNS / Front Door / CloudFront origins.
3. Validate with synthetic tests and SLO dashboards; communicate status.
4. Fail back after root-cause resolution through the same steps in reverse.

## Verification

Restore a backup into an isolated AWS account; verify data integrity and application start; measure achieved RTO/RPO.

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
