# Developer onboarding (golden path)

## Create a new service
In production, this is done via Backstage (Scaffolder template).

### What the template generates
- service code (FastAPI or your chosen runtime)
- Dockerfile (non-root)
- Helm chart (standard labels, probes, resources)
- Backstage `catalog-info.yaml` with OpenAPI placeholder
- Default CI workflow to build/scan/sign and update GitOps

## Deploy
- GitOps directory is updated automatically (or via PR)
- Argo CD syncs and deploys to `apps` namespace

## Expose API
- Ingress host set in GitOps values
- For protected APIs, put oauth2-proxy (OIDC) in front or use API Gateway

## Support model
- Product team owns SLO, alerts, runbook, and on-call for the service.
