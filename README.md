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

## 3) Quick start (blueprint / local view)

This repo includes:
- `platform/backstage/` (local docker-compose for Backstage)
- `platform/gitops/` (Argo CD ApplicationSet + sample apps directory)
- `platform/policies/` (Kyverno starter constraints)
- `services/sample-fastapi/` (a fully working service)

### Run Backstage locally
```bash
cd platform/backstage
docker compose up --build
```

### Deploy GitOps objects
In a real cluster, install Argo CD, then apply:
```bash
kubectl apply -k platform/gitops/bootstrap
```

---

## 4) Choose a cloud

This blueprint includes Terraform for AWS EKS (**minimal** and meant to be extended):
- `platform/terraform/aws-eks/`

Run:
```bash
cd platform/terraform/aws-eks
terraform init
terraform apply
```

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
