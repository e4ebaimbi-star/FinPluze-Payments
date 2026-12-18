# FinPulze Payments — Project Evidence Index

## 1. Project Overview

This document tracks implementation activities, verification results, security decisions, cost considerations, and submission evidence for the FinPulze Payments DevSecOps project.

Evidence must reflect actual work completed. Planned activities must not be presented as completed implementations.

## 2. Core Project Objectives

1. **Infrastructure as Code:** Provision AWS EC2, S3, and CloudWatch resources using Terraform.
2. **Container Security:** Deploy the FinPulze API and PostgreSQL using Docker, binding their host ports to `127.0.0.1` to prevent direct public access.
3. **Secure Ingress:** Configure Nginx as a reverse proxy and use DuckDNS with free Certbot/Let's Encrypt SSL.
4. **DevSecOps and CI/CD:** Build a GitHub Actions pipeline that scans for critical vulnerabilities using Trivy and deploys passing code to EC2 through SSH.
5. **Disaster Recovery:** Create timestamped database backups, upload them to S3, and schedule backups using a 12-hour Linux cron job.

## 3. Security and AI-Assisted Threat Mitigation

We will apply layered security controls to reduce risks associated with conventional and AI-assisted cyberattacks.

Controls to implement and verify include:

- Restrict AWS access through least-privilege IAM permissions.
- Restrict SSH access to an authorised administrative IP using `/32` CIDR notation.
- Keep database and API host ports bound to localhost.
- Store credentials outside source code and use protected GitHub Secrets where required.
- Run Trivy container and vulnerability scans.
- Use Checkov and Terrascan to identify Terraform security misconfigurations and policy violations.
- Generate and retain a Software Bill of Materials (SBOM) for application/container dependencies.
- Use OWASP ZAP for authorised dynamic security testing of the running application.
- Apply authentication, authorisation, input validation, and appropriate abuse protections before public exposure.
- Restrict GitHub Actions permissions and protect deployment credentials.
- Use CloudWatch logging and monitoring to support investigation and incident response.
- Test backup restoration rather than treating backup creation alone as proof of recovery.

AI-assisted attacks can increase the speed and scale of phishing, credential abuse, and vulnerability discovery. These controls reduce exposure and improve detection and recovery; they do not guarantee that attacks are impossible.

## 4. AWS Cost Optimisation

Cost management will be considered whenever infrastructure is created or changed.

- Use appropriately sized EC2 resources for the demonstration workload.
- Stop EC2 when it is not needed, while remembering that attached storage and some other resources may continue to incur charges.
- Monitor EBS storage, public IPv4, data transfer, and other applicable charges.
- Avoid unnecessary paid networking services, such as NAT Gateways, unless justified.
- Apply suitable S3 backup retention and lifecycle policies.
- Set CloudWatch log retention periods to avoid unnecessary storage costs.
- Review AWS billing and budgets with the account owner.
- Check regional pricing before introducing additional resources.
- Do not destroy or terminate shared resources without explicit authorisation.

## 5. Evidence Collection Standards

For each task:

1. Record the assigned task and the project objective it supports.
2. Document the implementation steps and relevant configuration.
3. Verify the result using commands, tests, AWS API responses, or scan reports.
4. Save meaningful outputs and reports in the appropriate evidence folder.
5. Record security decisions, findings, fixes, and outstanding risks.
6. Record cost implications and optimisation decisions.
7. Update the README and daily implementation record where relevant.

Screenshots may supplement evidence but should not replace machine-readable reports, configuration files, test results, or command outputs where those are available.

Never present an unrun scan or an unverified feature as completed.

## 6. Phase 1 — Terraform Infrastructure

**Evidence location:** `docs/EVIDENCE/phase-1-terraform/`

Evidence collected:

- `terraform-resource-list.txt`
- `terraform-main.tf`
- `terraform-variables.tf`
- `terraform-plan-no-changes.txt`
- `terraform-plan-security-group-description.txt`
- `aws-vpc-configuration.json`
- `aws-subnet-configuration.json`
- `aws-internet-gateway.json`
- `aws-route-table.json`
- `aws-security-group-rules.json`
- `aws-ec2-configuration.json`
- `ebs-encryption-default.json`
- `README.md`

### Security scanning

Checkov Terraform scans have been executed at multiple stages:

- `checkov-report.json` — Initial scan.
- `checkov-report-latest.json` — After IMDSv2 remediation.
- `checkov-report-after-sg-description.json` — After security group description improvement.
- `checkov-report-after-az-fix.json` — After availability zone configuration improvement.

The latest recorded scan reported 12 passed checks and 9 failed checks. Remaining findings require further assessment and remediation where appropriate.

Terrascan scanning remains outstanding.

### Outstanding infrastructure work

- Assess and address the remaining Checkov findings.
- Execute and document Terrascan scanning.
- Provision and verify S3 resources.
- Provision and verify CloudWatch resources.
- Regional EBS default encryption was enabled; the existing EC2 root volume remained unencrypted.

**Current status:** Foundational VPC, subnet, routing, security group, and EC2 infrastructure provisioned. Terraform validation passed. Checkov scanning completed, with outstanding findings under review. Terrascan, S3 and CloudWatch work remains outstanding.

## 7. Phase 2 — Application and Container Deployment

**Evidence location:** `docs/EVIDENCE/phase-2-application/`

Track:

- Dockerfile and application configuration.
- PostgreSQL deployment and health verification.
- API deployment and health verification.
- Localhost-only host port bindings.
- Application tests and database verification.
- Container vulnerability scan results.
- SBOM generation and review.
- Nginx reverse proxy configuration.
- DuckDNS and HTTPS configuration.
- OWASP ZAP test results when the application is ready for authorised testing.

**Current status:** The FastAPI application and PostgreSQL have been deployed and verified locally using Docker. The API image was built successfully, and the application returned HTTP 200 from its `/health` endpoint. PostgreSQL health and database authentication were verified. Both services use localhost-only host port bindings, and PostgreSQL data is stored in a dedicated Docker volume. Environment files were excluded from the Docker image. EC2 application deployment, container vulnerability scanning, SBOM generation, Nginx, DuckDNS and HTTPS configuration remain outstanding.

## 8. Phase 3 — Backup and Disaster Recovery

**Evidence location:** `docs/EVIDENCE/phase-3-backup-recovery/`

Track:

- Backup script.
- Timestamped backup files.
- S3 upload verification.
- Cron schedule configuration.
- Backup execution logs.
- Restore procedure and successful restoration test.
- Backup retention and storage cost decisions.

**Current status:** Pending implementation and verification.

## 9. Phase 4 — CI/CD and DevSecOps

**Evidence location:** `docs/EVIDENCE/phase-4-cicd-security/`

Track:

- GitHub Actions workflow.
- Trivy scan reports.
- Checkov and Terrascan reports where integrated into CI.
- SBOM generation and retention.
- OWASP ZAP reports where integrated into security testing.
- Deployment logs and verification.
- GitHub Actions permissions and secret-management controls.
- Pipeline failure handling and remediation records.
- `github-actions-secure-transfer-workflow.txt` — Workflow design, configuration review, validation status, and deployment limitations.

**Current status:** The initial GitHub Actions workflow has been created and reviewed. It is configured to trigger on pushes to `main` or manual dispatch, validate required deployment secrets, prepare SSH with strict host-key verification, package the application while excluding environment files, and transfer the archive to EC2 using SCP.

The `EC2_SSH_PRIVATE_KEY` repository secret has been configured. The remaining deployment secrets and EC2 connectivity must be verified before a live transfer can be tested.

The workflow currently performs secure code transfer only; remote extraction, Docker image rebuilding, container restart, and post-deployment health verification remain outstanding.

Actionlint was identified as a suitable static validation tool for GitHub Actions workflows, but it was not installed or executed during this implementation.

## 10. Daily Implementation Records

**Evidence location:** `docs/EVIDENCE/daily-implementation/`

Create one record for each assigned workday or implementation task.

Each record should contain:

- Date and assigned task.
- Relevant project objective.
- Implementation performed.
- Commands and configuration changed.
- Verification performed and actual result.
- Security controls and findings.
- AI-assisted threat considerations where relevant.
- AWS cost considerations.
- Evidence filenames and locations.
- Outstanding issues and next steps.

## 11. Submission and Security Review

Before submitting or sharing evidence:

- Remove credentials, private keys, passwords, tokens, and `.env` files.
- Exclude Terraform state, backups of state, and sensitive plan files.
- Review AWS account identifiers, resource IDs, ARNs and public IP addresses; redact them where disclosure is unnecessary.
- Preserve security-relevant configuration values needed to explain the implementation.
- Ensure reports correspond to actual tool executions.
- Clearly distinguish completed work, pending work, and proposed improvements.
