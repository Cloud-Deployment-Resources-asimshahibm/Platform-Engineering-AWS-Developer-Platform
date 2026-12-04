# RB-02 · Identity, SSO and privileged access

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 1 Foundation |
| **Owner** | Identity team + cloud foundation |
| **Duration** | 2 weeks |
| **Approvals** | CISO; identity governance owner |

## Prerequisites

- RB-01 complete. Okta licensed (P2 / ID Governance for Entra, or Okta Workforce Identity + Identity Governance).
- Role catalogue agreed (who needs which access, at which scope).

## Procedure

1. **Okta → IAM Identity Center.** In IAM Identity Center choose *External identity provider*; exchange SAML metadata with the
   Okta *AWS IAM Identity Center* app; enable **automatic provisioning (SCIM)** and push the `aws-*` Okta groups.
2. **Permission sets** (Terraform `aws_ssoadmin_permission_set`): `ReadOnly`, `Developer` (scoped, no IAM), `PlatformAdmin`,
   `SecurityAudit`, `BreakGlass`. Session duration ≤ 8 h (1 h for admin). Attach customer-managed policies, add permission boundaries.
3. **Assignments by group and account/OU** (`aws_ssoadmin_account_assignment`); no user-level assignments.
4. **Just-in-time elevation** for `PlatformAdmin` and prod write access: Okta access requests (or the AWS TEAM solution) grant a
   time-bound group membership after approval; access is removed on expiry.
5. **Break-glass:** two IAM users in the management account with hardware MFA, credentials in a sealed vault, use alerts on sign-in
   (EventBridge rule on `ConsoleLogin` for those users → PagerDuty P1).
6. **No long-lived keys:** SCP denies `iam:CreateAccessKey` except for break-glass; IAM Access Analyzer unused-access findings reviewed monthly.
7. **Okta hardening:** phishing-resistant MFA (FIDO2) for admins, device assurance policies, session lifetimes, ThreatInsight.
8. **SCIM to SaaS:** provision GitHub (Enterprise Managed Users), Atlassian, Datadog, PagerDuty and ServiceNow from Okta groups.

## Verification

```bash
aws sso-admin list-permission-sets --instance-arn <instance-arn>
aws identitystore list-groups --identity-store-id <id> --query "Groups[].DisplayName"
```
- A developer signs in through Okta, sees only assigned accounts, cannot assume `PlatformAdmin` without an approved request.
- Removing a user in Okta removes access to AWS and all SCIM-provisioned SaaS within the provisioning interval.

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
