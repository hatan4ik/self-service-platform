# Architecture Vision & Strategy (Client-Ready)

## Goals
1. **Self-Service**: teams ship services without filing tickets.
2. **Guardrails**: security & compliance are enforced by default.
3. **Scalability**: standard patterns for scaling apps and the platform.
4. **Automation**: everything is code; GitOps for deployments.
5. **Developer Experience**: “one button” golden path with sensible defaults.

---

## Platform principles (FAANG “paved road”)
- **Golden Paths**: templates that produce *secure, observable, deployable* services.
- **No snowflakes**: deviations are allowed but require explicit ownership + approvals.
- **Everything is declarative**: infra and apps managed via Git, not click-ops.
- **Multi-tenancy by design**: namespaces, RBAC, quotas, network policies.
- **Secure supply chain**: build provenance, scanning, signing, admission checks.
- **Shift-left**: policy checks in CI + enforced again in cluster.

---

## Reference stack (cloud-native)
**Portal / Catalog**
- Backstage (service catalog, templates, docs)

**CI/CD**
- GitHub Actions (or GitLab CI/Azure DevOps)
- Trivy scan, SBOM (Syft), signing (Cosign)

**Delivery**
- Argo CD (GitOps)
- App-of-apps / ApplicationSet pattern

**Runtime**
- Kubernetes (EKS/AKS/GKE)
- Ingress Controller (NGINX) + optional OIDC gate (oauth2-proxy)
- Optional service mesh (Linkerd/Istio) for mTLS + traffic policy

**Security**
- OIDC SSO, RBAC
- Kyverno policies (baseline)
- NetworkPolicies
- External Secrets Operator (recommended)

**Observability**
- Prometheus + Grafana (or Datadog/Dynatrace)
- OpenTelemetry for traces

---

## Standard “service contract”
Every service created by the platform should include:
- Dockerfile + runtime best practices (non-root, read-only FS where possible)
- Helm chart with standard labels/annotations
- Liveness/readiness probes
- Resource requests/limits + HPA hooks
- `/healthz` and `/readyz`
- OpenAPI spec published to catalog
- SLO placeholders + alert rules placeholders

---

## Self-service flow (end-to-end)
1. Developer opens Backstage → “Create service”
2. Template scaffolds repo:
   - app code, helm chart, OpenAPI, catalog descriptor
3. Developer pushes to Git; PR triggers CI:
   - unit tests
   - lint
   - build image
   - scan (Trivy)
   - SBOM (Syft)
   - sign (Cosign)
4. CI opens PR to `platform/gitops/apps/<service>/` with new image tag
5. Merge → Argo CD sync → deployment
6. Ingress exposes API; optional oauth2-proxy adds OIDC authentication
7. Backstage shows service, docs, and endpoint; data consumers onboard

---

## Scalability & reliability strategy
- **Horizontal scaling** with HPA (CPU/memory or custom metrics)
- **Progressive delivery** via Argo Rollouts (future enhancement)
- **Multi-AZ nodes** and PodDisruptionBudgets
- **Default resource quotas** per namespace to protect cluster
- **SLO-driven alerts** for customer-facing APIs

---

## Security strategy
- **Identity**: OIDC everywhere; remove shared credentials.
- **Least privilege**: per-team namespaces + RBAC roles.
- **Network**: deny-by-default egress (optional), allow-lists for dependencies.
- **Supply chain**:
  - signed images
  - SBOM
  - admission policy verifies signatures & disallows latest tags
- **Secrets**: externalize to cloud secret manager via ESO; no secrets in Git.

---

## Operating model
- Platform team owns:
  - cluster baseline, upgrades, guardrails, portal, CI templates
- Product teams own:
  - service code, SLOs, on-call, capacity planning, runbooks

---

## Roadmap (maturity)
**Phase 1 (4–6 weeks)**: GitOps, baseline policies, templates, sample services  
**Phase 2 (6–10 weeks)**: SSO, API auth, observability standardization, quotas  
**Phase 3 (10–16 weeks)**: progressive delivery, mesh/mTLS, multi-cluster, DR

