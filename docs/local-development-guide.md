# Local Development Guide

Complete guide to run and develop the self-service platform locally.

## Prerequisites

### 1. Required Tools
```bash
# Docker Desktop (includes Docker Compose)
# Download from: https://www.docker.com/products/docker-desktop

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Kind (Kubernetes in Docker) - for local K8s cluster
go install sigs.k8s.io/kind@v0.20.0
# OR download binary from: https://kind.sigs.k8s.io/docs/user/quick-start/
```

### 2. System Requirements
- Docker Desktop with 4GB+ RAM allocated
- 8GB+ system RAM
- 10GB+ free disk space

## Quick Start (Backstage Only)

For just the portal experience:

```bash
# Clone the repository
git clone <your-repo-url>
cd self-service-platform

# Start Backstage portal
make local-backstage

# Access Backstage at http://localhost:7007
```

## Full Local Development Setup

### Step 1: Create Local Kubernetes Cluster

```bash
# Create kind cluster with ingress support
cat <<EOF | kind create cluster --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: ssp-local
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
    protocol: TCP
  - containerPort: 443
    hostPort: 443
    protocol: TCP
EOF

# Verify cluster is running
kubectl cluster-info --context kind-ssp-local
kubectl get nodes
```

### Step 2: Install Local Container Registry

```bash
# Create local registry
docker run -d --restart=always -p 5000:5000 --name registry registry:2

# Connect registry to kind network
docker network connect kind registry

# Configure kind to use local registry
kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: local-registry-hosting
  namespace: kube-public
data:
  localRegistryHosting.v1: |
    host: "localhost:5000"
    help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
EOF
```

### Step 3: Install Local Infrastructure

#### Install NGINX Ingress Controller
```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# Wait for ingress controller to be ready
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s
```

#### Install ArgoCD
```bash
# Create ArgoCD namespace
kubectl create namespace argocd

# Install ArgoCD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for ArgoCD to be ready
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# Get ArgoCD admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo  # Add newline

# Port forward ArgoCD (run in separate terminal)
kubectl port-forward svc/argocd-server -n argocd 8080:443 &
```

#### Install Kyverno
```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm install kyverno kyverno/kyverno \
  --namespace kyverno \
  --create-namespace \
  --set replicaCount=1
```

### Step 4: Configure Local GitOps

```bash
# Update ArgoCD ApplicationSet for local development
cp platform/gitops/bootstrap/argocd-applicationset.yaml platform/gitops/bootstrap/argocd-applicationset-local.yaml

# Edit the local version to point to your local repo
sed -i 's|https://github.com/your-org/self-service-platform.git|file:///workspace|g' platform/gitops/bootstrap/argocd-applicationset-local.yaml

# Apply GitOps bootstrap
kubectl apply -k platform/gitops/bootstrap

# Apply Kyverno policies
kubectl apply -f platform/policies/kyverno/
```

### Step 5: Build and Deploy Sample Service Locally

```bash
# Build sample service for local registry
cd services/sample-fastapi

# Build and tag for local registry
docker build -t localhost:5000/sample-fastapi:local .

# Push to local registry
docker push localhost:5000/sample-fastapi:local

# Update local GitOps values
cd ../../platform/gitops/apps/sample-fastapi
cp values.yaml values-local.yaml

# Update for local registry
sed -i 's|repository: .*|repository: localhost:5000/sample-fastapi|g' values-local.yaml
sed -i 's|tag: .*|tag: "local"|g' values-local.yaml

# Apply local values
helm template sample-fastapi ../../services/sample-fastapi/charts/sample-fastapi \
  -f values-local.yaml \
  --namespace apps | kubectl apply -f -
```

### Step 6: Start Backstage with Full Integration

Create enhanced local Backstage config:

```bash
# Create enhanced app-config for local development
cat > platform/backstage/app-config.local-full.yaml <<EOF
app:
  title: Self-Service Platform (Local)
  baseUrl: http://localhost:7007

backend:
  baseUrl: http://localhost:7007
  listen:
    port: 7007
    host: 0.0.0.0

catalog:
  locations:
    - type: file
      target: ../../services/sample-fastapi/catalog-info.yaml
  rules:
    - allow: [Component, System, API, Resource, Location]

kubernetes:
  serviceLocatorMethod:
    type: 'multiTenant'
  clusterLocatorMethods:
    - type: 'config'
      clusters:
        - url: https://kubernetes.default.svc
          name: local-kind
          authProvider: 'serviceAccount'

argocd:
  baseUrl: http://localhost:8080
  username: admin
  # password: <get from kubectl command above>
EOF

# Update docker-compose for enhanced config
sed -i 's|app-config.local.yaml|app-config.local-full.yaml|g' platform/backstage/docker-compose.yml

# Start Backstage with full integration
cd platform/backstage
docker compose up --build
```

## Development Workflow

### 1. Develop a Service Locally

```bash
# Start the sample service locally for development
cd services/sample-fastapi

# Install dependencies
pip install -e .

# Run locally
uvicorn app.main:app --host 0.0.0.0 --port 8080 --reload

# Test locally
curl http://localhost:8080/v1/hello?name=local
```

### 2. Test Changes in Local Kubernetes

```bash
# Build new version
docker build -t localhost:5000/sample-fastapi:dev .
docker push localhost:5000/sample-fastapi:dev

# Update deployment
kubectl set image deployment/sample-fastapi sample-fastapi=localhost:5000/sample-fastapi:dev -n apps

# Test in cluster
kubectl port-forward svc/sample-fastapi 8081:80 -n apps &
curl http://localhost:8081/v1/hello?name=k8s
```

### 3. Test GitOps Flow

```bash
# Make a change to the service
echo "# Updated" >> services/sample-fastapi/app/main.py

# Build and push
docker build -t localhost:5000/sample-fastapi:v2 services/sample-fastapi/
docker push localhost:5000/sample-fastapi:v2

# Update GitOps values
sed -i 's|tag: ".*"|tag: "v2"|g' platform/gitops/apps/sample-fastapi/values-local.yaml

# Sync ArgoCD (or wait for auto-sync)
kubectl patch application sample-fastapi -n argocd --type merge -p '{"operation":{"sync":{"syncStrategy":{"hook":{"force":true}}}}}'
```

## Local Services Access

Once everything is running:

- **Backstage Portal**: http://localhost:7007
- **ArgoCD**: https://localhost:8080 (admin / <password-from-kubectl>)
- **Sample API**: http://localhost/v1/hello (via ingress)
- **Sample API Direct**: kubectl port-forward svc/sample-fastapi 8081:80 -n apps

## Troubleshooting

### Common Issues

**Kind cluster won't start:**
```bash
# Check Docker Desktop is running
docker info

# Delete and recreate cluster
kind delete cluster --name ssp-local
# Then recreate with Step 1 commands
```

**Local registry connection issues:**
```bash
# Check registry is running
docker ps | grep registry

# Test registry connectivity
curl http://localhost:5000/v2/_catalog
```

**ArgoCD applications not syncing:**
```bash
# Check ArgoCD logs
kubectl logs -n argocd deployment/argocd-application-controller

# Force sync
kubectl patch application sample-fastapi -n argocd --type merge -p '{"spec":{"syncPolicy":{"automated":{"prune":true,"selfHeal":true}}}}'
```

**Backstage can't connect to Kubernetes:**
```bash
# Check kubectl context
kubectl config current-context

# Should be: kind-ssp-local
```

### Reset Local Environment

```bash
# Stop all port forwards
pkill -f "kubectl port-forward"

# Delete kind cluster
kind delete cluster --name ssp-local

# Remove local registry
docker stop registry && docker rm registry

# Clean up Docker
docker system prune -f
```

## Development Tips

### 1. Hot Reload Development

```bash
# Use skaffold for continuous development (optional)
# Install: https://skaffold.dev/docs/install/

# Create skaffold.yaml in service directory
cat > services/sample-fastapi/skaffold.yaml <<EOF
apiVersion: skaffold/v4beta6
kind: Config
build:
  artifacts:
  - image: localhost:5000/sample-fastapi
    context: .
deploy:
  helm:
    releases:
    - name: sample-fastapi
      chartPath: charts/sample-fastapi
      namespace: apps
      valuesFiles:
      - ../../platform/gitops/apps/sample-fastapi/values-local.yaml
EOF

# Run continuous development
cd services/sample-fastapi
skaffold dev --port-forward
```

### 2. Debug Services

```bash
# Get logs
kubectl logs -f deployment/sample-fastapi -n apps

# Shell into pod
kubectl exec -it deployment/sample-fastapi -n apps -- /bin/sh

# Debug networking
kubectl run debug --image=nicolaka/netshoot -it --rm -- /bin/bash
```

### 3. Test Policies

```bash
# Test Kyverno policies
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: test-bad-image
  namespace: apps
spec:
  replicas: 1
  selector:
    matchLabels:
      app: test
  template:
    metadata:
      labels:
        app: test
    spec:
      containers:
      - name: test
        image: nginx:latest  # Should be blocked by policy
EOF

# Should see policy violation
kubectl get events -n apps | grep PolicyViolation
```

## Next Steps

1. **Add more services** - Use the sample-fastapi as a template
2. **Customize Backstage** - Add your own templates and plugins  
3. **Enhance policies** - Add more Kyverno rules for your needs
4. **Add monitoring** - Install Prometheus/Grafana locally
5. **Test CI/CD** - Set up GitHub Actions to work with local registry

## Production Migration

When ready to move to production:

1. Follow the [AWS Deployment Guide](aws-deployment-guide.md)
2. Update container registry from localhost:5000 to ECR
3. Configure proper DNS and TLS certificates
4. Set up proper authentication and RBAC
5. Add monitoring and alerting