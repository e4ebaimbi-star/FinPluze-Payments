# Phase 4: CI/CD and Security Evidence

## 1. Project Overview

This phase documents the CI/CD workflow and security validation implemented for the FinPluze Payments project.

The GitHub Actions workflow is located at:

`.github/workflows/deploy.yml`

It automates security checks and provides a gated mechanism for securely transferring the application archive to the EC2 instance.

## 2. GitHub Actions Workflow

The workflow is configured to run on:

- Pushes to the `main` branch.
- Pushes to the `feature/terraform-provisioning` branch.
- Manual execution through `workflow_dispatch`.

The workflow contains two jobs:

### Security Job

The security job performs three security checks:

**Gitleaks – Secret Scanning**
- Action: `gitleaks/gitleaks-action`
- Version: v3.0.0
- Pinned to a full commit SHA.
- Uses a full Git history checkout.
- Scans repository content for exposed secrets.
- Runs before the EC2 transfer job.

**Zizmor – GitHub Actions Security Audit**
- Action: `zizmorcore/zizmor-action`
- Action version: v0.9.0
- Hosted CLI version: 1.33.0
- Pinned to a full commit SHA.
- Audits the workflow for GitHub Actions security weaknesses.
- Advanced Security upload disabled.

**Trivy – Terraform Configuration Scanning**
- Action: `aquasecurity/trivy-action`
- Version: v0.36.0
- Scans Terraform configuration in the `infra` directory.
- Generates a JSON report.
- Uploads the report as a GitHub Actions artifact when the report exists.
- Artifact retention: 30 days.

Note: Trivy currently uses `exit-code: '0'`. Findings are recorded but do not independently block the transfer job.

### Secure Transfer Job

The transfer job depends on successful completion of the security job.

It is gated by a manual workflow dispatch and requires `deploy_to_ec2` to be explicitly set to `true`.

It performs the following operations when authorized:

1. Checks out the repository.
2. Validates the required EC2 secrets.
3. Prepares SSH credentials with restricted file permissions.
4. Verifies the SSH private key.
5. Packages the application while excluding environment files and unnecessary cache directories.
6. Transfers the application archive to EC2 using SCP.
7. Uses strict SSH host-key verification.

**Deployment limitation:** The current workflow securely transfers the application archive but does not yet extract it, rebuild Docker images, restart containers, or perform a deployment health check. It should therefore be described as a secure transfer workflow rather than a complete automated deployment.

## 3. Local Security Validation

### Actionlint

- Version: 1.7.12
- Result: PASS
- No workflow errors reported.

Evidence:
- `actionlint-validation.txt`

### YAML Validation

- Result: PASS
- Workflow YAML syntax validated successfully.

### Gitleaks

- Version: 8.30.1
- Git history scan: 4 commits scanned.
- Git history scan result: No leaks found.
- Working-tree scan: approximately 18.04 MB.
- Working-tree scan result: No leaks found.
- Redaction: 100%.

Evidence:
- `gitleaks-git-history-report.json`
- `gitleaks-working-tree-report.json`

### Zizmor

- Local version: 1.33.1
- Result: No unsuppressed findings.
- Four findings suppressed.
- Offline mode warning reported.

Evidence:
- `zizmor-report.txt`

**Qualification:** The offline audit may not perform all available checks. The result should not be interpreted as proof that every possible workflow security issue has been eliminated.

## 4. CI Security Validation Evidence

The workflow was validated locally after integrating Gitleaks and Zizmor.

Evidence:
- `ci-security-validation.txt`

The validation confirmed:
- Actionlint passed.
- YAML syntax was valid.
- Gitleaks integration was present.
- Zizmor integration was present.
- Trivy scanning remained configured.
- The transfer job depends on the security job.

## 5. Hosted GitHub Actions Validation

**Result: SUCCESS**

The updated workflow was executed successfully on GitHub Actions.

Execution details:

- Workflow: Deploy FinPluze to EC2
- Branch: `feature/terraform-provisioning`
- Commit: `6540201`
- Date: 2026-12-21

Job results:

- Security: Successful.
- Securely Transfer Application to EC2: Skipped.

The transfer job was skipped as expected because the workflow was triggered by a branch push rather than an approved manual workflow dispatch.

**Deployment status:** No EC2 transfer or deployment was performed.

Evidence:
- `github-actions-hosted-run.txt`

This confirms that the hosted CI security workflow completed successfully. It does not establish that the application has been deployed to EC2.

## 6. Evidence Files

| Evidence file | Description |
|---|---|
| `README.md` | Phase 4 documentation |
| `actionlint-validation.txt` | Actionlint validation result |
| `zizmor-report.txt` | Local Zizmor audit |
| `gitleaks-git-history-report.json` | Git history scan report |
| `gitleaks-working-tree-report.json` | Working-tree scan report |
| `ci-security-validation.txt` | Local CI workflow validation |
| `github-actions-secure-transfer-workflow.txt` | Workflow configuration evidence |
| `github-actions-hosted-run.txt` | Successful hosted GitHub Actions execution |

## 7. Outstanding Tasks

The following tasks remain outstanding:

- Assess remaining Terraform security findings.
- Obtain the necessary authorization before any live EC2 transfer.
- Verify required GitHub repository secrets and EC2 connectivity before live transfer.
- Complete the EC2 application deployment process.
- Implement application extraction, Docker rebuild and container restart steps.
- Add deployment health checks.

## 8. Current Phase Status

**Completed locally:**
- GitHub Actions workflow configuration.
- Actionlint validation.
- YAML syntax validation.
- Gitleaks local scans.
- Zizmor local audit.
- Gitleaks and Zizmor CI integration.
- Trivy Terraform scan configuration.
- Secure SSH/SCP transfer configuration.

**Verified on GitHub Actions:**
- Hosted workflow execution succeeded.
- Security job completed successfully.
- EC2 transfer job was correctly skipped on a push event.

**Not yet completed:**
- Live EC2 transfer.
- Complete automated application deployment.
- Deployment health checks.

## 9. Evidence Integrity

All evidence in this directory represents actual local tool outputs, documented workflow configuration, or verified hosted workflow results.

Local validation and successful hosted CI execution do not establish that the application has been deployed. Outstanding tasks are explicitly separated from completed work.