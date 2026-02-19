# Platform-Operations

Operational repository for platform engineering assets (health checks, patch compliance, identity, AD, PKI, recovery, automation, and incident playbooks).

## Structure
- **HealthChecks/**: Service health checks, monitoring scripts, runbooks
- **PatchCompliance/**: Compliance reporting, remediation, dashboards
- **Identity/**: Entra ID / IAM operational scripts and SOPs
- **ActiveDirectory/**: AD operational scripts, checks, recovery steps
- **PKI/**: Certificate services, connectors, lifecycle automation
- **Recovery/**: DR runbooks, forest recovery, restore procedures
- **Automation/**: Scheduled tasks, reusable modules, pipelines
- **IncidentPlaybooks/**: Standard response playbooks and checklists
- **Documentation/**: SOPs, governance, standards, onboarding
- **Architecture/**: Diagrams, design docs, decision records
- **.github/workflows/**: CI checks / automation pipelines

## Conventions (starter)
- Use clear names: `Verb-Noun` for PowerShell (e.g., `Get-PatchCompliance.ps1`)
- Store outputs in `Output/` locally (not committed by default)
- Do not commit secrets, certificates, or private keys
