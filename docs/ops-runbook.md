# Platform ops runbook (starter)

## Daily checks
- Argo CD: sync status, drift, failing apps
- Cluster: node pressure, pod restarts, PDB violations
- Vulnerabilities: Trivy reports + dependency updates

## Weekly checks
- Kubernetes upgrades plan
- Policy violations review (Kyverno in Audit mode -> enforce selectively)
- Cost review: idle nodes, overprovisioned workloads

## Incident response
- Argo CD outage: revert to last known good; restore controller
- Registry outage: apps continue running; pause deploys
- Bad deployment: rollback by reverting GitOps commit
