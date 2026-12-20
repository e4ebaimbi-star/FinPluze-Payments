# Phase 1: Terraform Infrastructure Provisioning Evidence

## Project
FinPulze Payments

## Objective
Provision the foundational AWS infrastructure using Terraform,
with particular attention to network security and controlled access.

## Evidence files

| File | Description |
|---|---|
| terraform-resource-list.txt | Lists Terraform-managed resources and data sources |
| terraform-main.tf | Terraform infrastructure configuration |
| terraform-variables.tf | Terraform input variable definitions |
| aws-vpc-configuration.json | Actual AWS VPC configuration |
| aws-subnet-configuration.json | Actual AWS subnet configuration |
| aws-internet-gateway.json | Internet Gateway configuration and attachment |
| aws-route-table.json | VPC routing configuration |
| aws-security-group-rules.json | AWS inbound and outbound security rules |
| aws-ec2-configuration.json | EC2 instance configuration |
| terraform-plan-security-group-description.txt | Latest Terraform plan showing one in-place security group description update, with no additions or destructions |
| ebs-encryption-default.json | Regional EBS default encryption configuration |
| checkov-report.json | Initial Checkov Terraform security scan |
| checkov-report-latest.json | Checkov scan after IMDSv2 remediation |
| checkov-report-after-sg-description.json | Checkov scan after security group description improvement |
| checkov-report-after-az-fix.json | Checkov scan after availability zone configuration improvement |
| terraform-plan-no-changes.txt | Earlier Terraform plan showing no proposed changes |

## Security decisions

1. A dedicated VPC was created for network isolation.
2. SSH access was restricted using an administrative IP with /32 CIDR notation.
3. HTTP and HTTPS were allowed for public web traffic.
4. Unnecessary inbound ports were not opened.
5. PostgreSQL and FastAPI were bound to localhost during application deployment.
6. Terraform variable files, state files and private keys were excluded from Git.
7. Regional EBS default encryption was enabled. The existing EC2 root volume remained unencrypted; enabling the regional default does not retroactively encrypt existing volumes.

## Verification approach

1. Evidence was collected using Terraform CLI and AWS CLI commands.
2. AWS JSON files represent actual AWS API responses.
3. Terraform formatting and validation checks completed successfully.
4. Checkov scans were executed at multiple stages. The latest recorded scan reported 12 passed checks and 9 failed checks.
5. A subsequent Terraform plan proposed only an in-place security group outbound-rule description update. No resources were proposed for addition or destruction. The change has not yet been applied.

## Submission precautions

Before sharing this folder publicly, redact AWS resource IDs, ARNs, account identifiers, administrator IP addresses and other sensitive infrastructure details.

Never include private keys, credentials, environment files or Terraform state files.

## Status

- Foundational AWS infrastructure provisioning completed.
- Terraform formatting and validation passed.
- Checkov, Terrascan and Trivy scanning completed locally; findings remain under review.
- S3 and CloudWatch provisioning remain outstanding.
- Evidence collection and security review are ongoing.

## Terrascan Security Scan

Terrascan v1.19.9 was used to scan the Terraform configuration in the `infra/` directory.

**Scan results:**
- Policies validated: 144
- Policy violations: 5
- High severity: 2
- Low severity: 3
- Medium severity: 0

**Report:** `terrascan-report.json`

The findings included:
- EC2 detailed monitoring not enabled.
- VPC Flow Logs not enabled.
- Public HTTP and HTTPS ingress rules.
- An SSH access finding requiring review against the configured `admin_cidr` restriction.

These findings have been recorded for security review. Public HTTP/HTTPS access may be intentional for the web application, while monitoring and flow logging have potential cost implications. No infrastructure changes were made as part of this scan.

**Tool maintenance note:** Terrascan v1.19.9 is archived and no longer actively maintained. Its results are retained as project evidence; a maintained alternative should be considered for future scanning.

## Trivy Infrastructure Security Scan

Trivy v0.77.0 was used to scan the Terraform configuration in the `infra/` directory.

**Scan results:**
- Misconfigurations detected: 6
- Critical: 1
- High: 3
- Medium: 1
- Low: 1

**Report:** `trivy-report.json`

The findings covered unrestricted security group egress, root block device encryption, public IP assignment, IMDSv2 token configuration, missing security group rule descriptions, and disabled VPC Flow Logs.

Some findings require contextual review. In particular, public IP assignment supports the current public web-server architecture, while unrestricted egress, encryption configuration, and network logging require further assessment.

The scanner also reported that values for `admin_cidr` and `key_name` were unavailable during static evaluation. This limitation should be considered when interpreting the results.

No Terraform infrastructure changes were made during this scan.

The IMDSv2-related finding requires additional review because the Terraform configuration specifies `HttpTokens = "required"`. The scanner result should be reconciled against the actual resource configuration before classifying it as an unresolved security weakness.