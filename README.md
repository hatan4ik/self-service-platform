# Self-Service Platform (Reference Implementation)

This repo is a **FAANG-style "paved road"** starter kit for building an internal platform that lets teams:
- self-serve creation of new containerized services (golden path scaffolding)
- build/test/scan/sign/publish container images
- deploy to Kubernetes via **GitOps (Argo CD)**
- expose **secure API endpoints** (Ingress + optional OIDC gate) and publish **OpenAPI** docs to an internal catalog

> You can run this as a blueprint for a client, then evolve it into a production platform.

---

## 1) What you get

### Self-service workflow (developer experience)
1. **Portal** (Backstage) offers a template: *“Create a service”*
2. Template scaffolds a repo with:
   - FastAPI service + Dockerfile
   - Helm chart + default SLO/alerts placeholders
   - OpenAPI published to catalog
3. Developer merges → CI builds, scans, signs image → updates GitOps
4. Argo CD syncs to cluster → service is deployed
5. API is exposed via Ingress, optionally protected with OIDC (oauth2-proxy)
6. Consumers discover endpoints + docs in Backstage

### Platform workflow (SRE/Platform)
- Kubernetes baseline + namespaces + RBAC
- Policy-as-code guardrails (Kyverno examples)
- Standard monitoring hooks (Prometheus annotations placeholders)
- GitOps app-of-apps pattern with ApplicationSet

---

## 2) Architecture overview

```
                +-------------------+
Developer <----> | Backstage Portal  |
                +---------+---------+
                          |
                          v  (scaffold repo + register)
                 +--------+--------+
                 | Source Repos    |
                 | (services)      |
                 +---+--------+----+
                     |        |
     CI build/scan/sign       | GitOps PR (manifests)
                     v        v
                +----+--------+----+
                | Container Registry|
                | (ECR/ACR/GCR)     |
                +----+--------+----+
                     |        ^
                     v        |
                +----+--------+----+
                | Argo CD (GitOps) |
                +----+--------+----+
                     |
                     v
               +-----+-------------------+
               | Kubernetes Cluster      |
               |  - Namespaces/RBAC      |
               |  - NetworkPolicy        |
               |  - Kyverno Guardrails   |
               |  - Ingress/API exposure |
               +-------------------------+
```

---

## 3) Quick start

### Local Development
For local development and testing:
```bash
# Quick Backstage-only setup
make local-backstage

# Full local Kubernetes setup
# See: docs/local-development-guide.md
```

### AWS Production Deployment
For AWS EKS deployment:
```bash
# Deploy EKS cluster
cd platform/terraform/aws-eks
terraform init && terraform apply

# Full setup guide
# See: docs/aws-deployment-guide.md
```

**📖 Comprehensive Guides:**
- **[Local Development Guide](docs/local-development-guide.md)** - Complete local setup with Kind + ArgoCD
- **[AWS Deployment Guide](docs/aws-deployment-guide.md)** - Production EKS deployment walkthrough

---

## 4) Deployment Options

### AWS EKS (Production)
Complete production setup with EKS, ECR, ArgoCD, and monitoring:
- **[📖 AWS Deployment Guide](docs/aws-deployment-guide.md)** - Step-by-step production deployment
- Terraform for EKS cluster: `platform/terraform/aws-eks/`
- Includes ECR setup, ArgoCD installation, and security configuration

### Local Development
Full local development environment with Kind:
- **[📖 Local Development Guide](docs/local-development-guide.md)** - Complete local setup
- Kind cluster with local registry
- ArgoCD + Backstage integration
- Hot-reload development workflow

---

## 5) Production checklist (high level)

- SSO (OIDC) for portal + APIs
- Image signing + admission verification (cosign + Kyverno policy)
- Namespace isolation + NetworkPolicies
- Secrets via External Secrets Operator (ESO)
- Rate limiting, quotas, and API keys for consumers
- Observability: metrics, logs, traces (OpenTelemetry)
- DR, backups, multi-AZ, cost controls, and runbooks

See `docs/architecture.md` for the detailed strategy.
