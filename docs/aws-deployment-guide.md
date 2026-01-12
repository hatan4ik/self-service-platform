# AWS Deployment Guide

Complete step-by-step guide to deploy the self-service platform on AWS EKS.

## Prerequisites

### 1. AWS CLI Setup
```bash
# Install AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure credentials
aws configure
# Enter: Access Key ID, Secret Access Key, Region (us-east-1), Output format (json)
```

### 2. Required Tools
```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Terraform
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Install Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
```

### 3. Required AWS Permissions
Your AWS user/role needs:
- `AmazonEKSClusterPolicy`
- `AmazonEKSWorkerNodePolicy` 
- `AmazonEKS_CNI_Policy`
- `AmazonEC2ContainerRegistryReadOnly`
- VPC and EC2 management permissions

## Step 1: Deploy EKS Cluster

```bash
cd platform/terraform/aws-eks

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy (takes 15-20 minutes)
terraform apply -auto-approve

# Get cluster credentials
aws eks update-kubeconfig --region us-east-1 --name ssp-eks

# Verify cluster access
kubectl get nodes
```

## Step 2: Create ECR Repository

```bash
# Create ECR repository for sample service
aws ecr create-repository --repository-name sample-fastapi --region us-east-1

# Get ECR login token
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
```

## Step 3: Install ArgoCD

```bash
# Create ArgoCD namespace
kubectl create namespace argocd

# Install ArgoCD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for ArgoCD to be ready
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# Get ArgoCD admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Port forward to access ArgoCD UI (run in separate terminal)
kubectl port-forward svc/argocd-server -n argocd 8080:443
# Access at https://localhost:8080 (username: admin, password from above)
```

## Step 4: Install Additional Components

### Install NGINX Ingress Controller
```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=LoadBalancer
```

### Install Kyverno (Policy Engine)
```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm install kyverno kyverno/kyverno \
  --namespace kyverno \
  --create-namespace
```

## Step 5: Configure Repository URLs

Update hardcoded Git repository URLs:

```bash
# Update ArgoCD ApplicationSet
sed -i 's|https://github.com/your-org/self-service-platform.git|https://github.com/YOUR-USERNAME/self-service-platform.git|g' platform/gitops/bootstrap/argocd-applicationset.yaml

# Update GitHub Actions workflow
sed -i 's|ghcr.io/${{ github.repository_owner }}|<account-id>.dkr.ecr.us-east-1.amazonaws.com|g' .github/workflows/ci-build-scan-sign-and-gitops.yml
```

## Step 6: Deploy GitOps Applications

```bash
# Apply GitOps bootstrap
kubectl apply -k platform/gitops/bootstrap

# Apply Kyverno policies
kubectl apply -f platform/policies/kyverno/

# Verify ArgoCD applications
kubectl get applications -n argocd
```

## Step 7: Build and Deploy Sample Service

```bash
# Build and push sample service to ECR
cd services/sample-fastapi

# Build image
docker build -t <account-id>.dkr.ecr.us-east-1.amazonaws.com/sample-fastapi:v1.0.0 .

# Push to ECR
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/sample-fastapi:v1.0.0

# Update GitOps values
sed -i 's|repository: .*|repository: <account-id>.dkr.ecr.us-east-1.amazonaws.com/sample-fastapi|g' ../../platform/gitops/apps/sample-fastapi/values.yaml
sed -i 's|tag: .*|tag: "v1.0.0"|g' ../../platform/gitops/apps/sample-fastapi/values.yaml

# Commit changes
git add ../../platform/gitops/apps/sample-fastapi/values.yaml
git commit -m "Update sample-fastapi image for AWS ECR"
git push
```

## Step 8: Verify Deployment

```bash
# Check if sample service is running
kubectl get pods -n apps

# Get service endpoint
kubectl get ingress -n apps

# Test the API
curl http://<ingress-ip>/v1/hello?name=aws
```

## Step 9: Access Backstage (Optional)

For production Backstage on EKS:

```bash
# Create Backstage namespace
kubectl create namespace backstage

# Create ConfigMap with app-config
kubectl create configmap backstage-config \
  --from-file=platform/backstage/app-config.local.yaml \
  -n backstage

# Deploy Backstage (you'll need to create a proper Kubernetes deployment)
# This is beyond the basic setup - see production checklist
```

## Production Checklist

### Security
- [ ] Configure OIDC authentication for ArgoCD
- [ ] Set up AWS IAM roles for service accounts (IRSA)
- [ ] Enable EKS cluster logging
- [ ] Configure network policies
- [ ] Set up External Secrets Operator for secret management

### Monitoring
- [ ] Install Prometheus and Grafana
- [ ] Configure CloudWatch integration
- [ ] Set up log aggregation (Fluent Bit → CloudWatch)
- [ ] Configure alerting rules

### Networking
- [ ] Configure custom domain for ingress
- [ ] Set up TLS certificates (cert-manager + Let's Encrypt)
- [ ] Configure WAF for public endpoints

### Backup & DR
- [ ] Configure EBS volume snapshots
- [ ] Set up cross-region backup strategy
- [ ] Document disaster recovery procedures

## Troubleshooting

### Common Issues

**EKS cluster creation fails:**
```bash
# Check AWS credentials and permissions
aws sts get-caller-identity
aws iam list-attached-user-policies --user-name <your-username>
```

**ArgoCD applications not syncing:**
```bash
# Check ArgoCD logs
kubectl logs -n argocd deployment/argocd-application-controller
```

**Pods stuck in ImagePullBackOff:**
```bash
# Check ECR authentication
kubectl get events -n apps
aws ecr describe-repositories
```

### Cleanup

To destroy everything:
```bash
# Delete ArgoCD applications first
kubectl delete applications --all -n argocd

# Delete Kubernetes resources
kubectl delete -k platform/gitops/bootstrap
kubectl delete -f platform/policies/kyverno/

# Destroy EKS cluster
cd platform/terraform/aws-eks
terraform destroy -auto-approve

# Delete ECR repository
aws ecr delete-repository --repository-name sample-fastapi --force --region us-east-1
```

## Cost Optimization

- Use Spot instances for non-critical workloads
- Enable cluster autoscaler
- Set up resource quotas per namespace
- Monitor costs with AWS Cost Explorer
- Consider using Fargate for serverless workloads

## Next Steps

1. Set up CI/CD pipeline with GitHub Actions
2. Configure OIDC authentication
3. Add monitoring and alerting
4. Implement proper secret management
5. Set up multi-environment strategy (dev/staging/prod)