# RB-01 · Landing zone foundation

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 1 Foundation |
| **Owner** | Cloud foundation workstream |
| **Duration** | 2–3 weeks |
| **Approvals** | Architecture review board; CISO for guardrail baseline |

## Prerequisites

- Executive approval of the target structure (Management, Log Archive, Audit (Security Tooling), Network, Shared Services, Platform, Sandbox, Workloads (per product × env)).
- Billing / enterprise agreement in place; approved region list; tagging standard agreed.
- Break-glass procedure approved by security.

## Target structure

```text
Root
├── Security            Log Archive, Audit (security tooling, delegated admin)
├── Infrastructure      Network (Transit Gateway, inspection), Shared Services (CI runners, Artifactory, DNS)
├── Platform            EKS platform accounts (nonprod, prod), observability
├── Workloads
│   ├── NonProd         <app>-dev, <app>-test, <app>-staging
│   └── Prod            <app>-prod
├── Sandbox             time-boxed experimentation, budget-capped
├── Policy Staging      test new SCPs/controls before rollout
└── Suspended           closed accounts (deny-all SCP)
```

## Procedure

1. **Secure the management account.** Enable MFA (hardware key) on root, remove root access keys, set alternate contacts,
   enable IAM Identity Center in the home region. Use the management account only for Organizations, billing and Control Tower.
2. **Set up Control Tower** (console wizard or API) in the home region with governed regions limited to the approved list:
   ```bash
   aws controltower create-landing-zone --landing-zone-version <latest-version> \
     --manifest file://landing-zone-manifest.json      # governedRegions, organizationStructure, centralizedLogging, securityRoles
   aws controltower get-landing-zone-operation --operation-identifier <id>
   ```
   This creates the Security OU, Log Archive and Audit accounts, the organization CloudTrail and AWS Config.
3. **Create the OUs** above (`aws organizations create-organizational-unit`) and register them with Control Tower.
4. **Enable controls.** Mandatory controls are on by default. Enable the strongly recommended and the elective controls from
   the platform baseline (Control Catalog), per OU, through Terraform (`aws_controltower_control`), for example: disallow public
   S3, require EBS encryption, disallow internet gateways in Workloads OUs, and proactive controls for CloudFormation.
5. **Service control policies.** Manage with Terraform (`aws_organizations_policy`, `aws_organizations_policy_attachment`). Baseline:
   deny leaving the organization; deny disabling CloudTrail, Config, GuardDuty and Security Hub; deny non-approved regions
   (exempting global services); deny root user actions; deny IAM user access-key creation outside break-glass. Roll out through
   **Policy Staging** first.
6. **Delegated administrators** (Audit account): Security Hub, GuardDuty, Inspector, Macie, Config, IAM Access Analyzer, Firewall Manager:
   ```bash
   aws organizations register-delegated-administrator --account-id <audit-id> --service-principal guardduty.amazonaws.com
   aws guardduty enable-organization-admin-account --admin-account-id <audit-id>
   aws securityhub enable-organization-admin-account --admin-account-id <audit-id>
   aws inspector2 enable-delegated-admin-account --delegated-admin-account-id <audit-id>
   ```
   Enable auto-enrolment of new accounts for each service (organization configuration).
7. **Account vending.** Deploy **Account Factory for Terraform (AFT)** in a dedicated AFT management account. Account requests
   are Terraform files in a Git repository; global and account-level customizations apply the baseline (budgets, IAM roles,
   VPC attachment, tags).
8. **Security Lake** (optional but recommended) in the Log Archive account, subscribed by Splunk.

## Verification

```bash
aws organizations list-organizational-units-for-parent --parent-id <root-id>
aws controltower list-enabled-controls --target-identifier <ou-arn>
aws organizations list-policies --filter SERVICE_CONTROL_POLICY
aws guardduty list-organization-admin-accounts
```
- Create a test account through AFT; confirm CloudTrail, Config, GuardDuty, Security Hub and Inspector are active in it within 30 minutes.
- Attempt a denied action in a test account (for example, create a resource in a non-approved region); the request must be denied by SCP.

## Rollback

Guardrails are rolled out to the staging scope first; revert the Terraform commit to remove a policy. Do not delete accounts or
subscriptions to roll back; move them to the suspended / decommissioned scope.

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
