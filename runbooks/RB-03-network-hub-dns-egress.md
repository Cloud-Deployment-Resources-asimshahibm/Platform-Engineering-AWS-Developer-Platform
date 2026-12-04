# RB-03 · Network hub, DNS and egress inspection

| | |
|---|---|
| **Platform** | AWS Developer Platform |
| **Phase** | 1 Foundation |
| **Owner** | Network engineering |
| **Duration** | 2–3 weeks |
| **Approvals** | Network architecture + security |

## Prerequisites

- RB-01 complete; IP address plan approved (no overlap with on-premises).
- Egress allow-list baseline agreed with security.

## Procedure

1. **Network account:** Transit Gateway (one per region) shared via AWS RAM to the organization; route tables per segment
   (`prod`, `nonprod`, `shared`, `inspection`); appliance mode on the inspection attachment.
2. **Inspection VPC** with **AWS Network Firewall** (stateful rules: domain allow-lists for egress, Suricata IPS rules, TLS inspection
   where policy allows); all spoke egress and east-west between segments routed through it. Central NAT gateways in the egress VPC.
3. **IP address management:** Amazon VPC IPAM pools per region and environment; non-overlapping with on-premises.
4. **Spoke VPCs** (vended by AFT): private subnets only for workloads, TGW attachment, no internet gateway in Workloads OUs (SCP/control).
5. **VPC endpoints** centralised in Shared Services (interface endpoints for ECR, STS, KMS, Secrets Manager, CloudWatch, SSM) with
   Route 53 private hosted zones shared to spokes; S3/DynamoDB gateway endpoints per VPC.
6. **DNS:** Route 53 Resolver inbound/outbound endpoints for hybrid DNS; Resolver rules shared via RAM; Route 53 Resolver DNS Firewall.
7. **Ingress:** CloudFront + AWS WAF (managed rule groups, rate limiting, Bot Control) → ALB in the workload VPC; Shield Advanced for tier 1.
8. **Hybrid:** Direct Connect (redundant, MACsec where available) to the TGW via Direct Connect gateway; Site-to-Site VPN backup.
9. **Logging:** VPC Flow Logs (all VPCs) and Network Firewall alert/flow logs to the Log Archive account → Splunk.

## Verification

- From a test workload: allowed FQDN reachable, non-allowed FQDN blocked and logged by the firewall.
- Private endpoint names resolve to private IPs from spokes and from on-premises.
- No route to the internet from workload subnets except through the firewall (check effective routes).
- Flow logs and firewall logs visible in the SIEM.

## Rollback

Firewall rule changes are versioned (Terraform); revert the commit. Route changes are staged per spoke.

## Evidence to retain

Pull requests and approvals, pipeline / Terraform run logs, screenshots or exports of the verification step, and the change record.
Store evidence in the change record (ServiceNow) or the platform's evidence repository for audit.
