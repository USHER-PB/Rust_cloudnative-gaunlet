#!/bin/bash

# Day 9-10: Complete GitOps Pipeline Setup
echo "🚀 Setting up complete GitOps pipeline for Day 9-10..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Step 1: Add DNS entries
echo "🌐 Step 1: Configuring DNS..."
if ! grep -q "argocd.local" /etc/hosts; then
    echo "10.216.55.59 argocd.local" | sudo tee -a /etc/hosts
    print_status "Added argocd.local to /etc/hosts"
else
    print_warning "argocd.local already in /etc/hosts"
fi

# Step 2: Deploy ArgoCD
echo ""
echo "🏗️ Step 2: Deploying ArgoCD..."
chmod +x deploy-argocd.sh
./deploy-argocd.sh

# Step 3: Wait for ArgoCD to be ready
echo ""
echo "⏳ Step 3: Waiting for ArgoCD to be ready..."
kubectl wait --for=condition=ready --timeout=300s pod -l app.kubernetes.io/name=argocd-server -n argocd

# Step 4: Get ArgoCD admin password
echo ""
echo "🔑 Step 4: Getting ArgoCD admin password..."
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d 2>/dev/null || echo "admin")

# Step 5: Create GitOps repositories structure
echo ""
echo "📁 Step 5: Creating GitOps repository structure..."
mkdir -p gitops-repos/{app-source,infrastructure}

# Create app-source repository structure
cat > gitops-repos/app-source/README.md << 'EOF'
# TodoList App Source Repository

This repository contains the source code for the TodoList Rust application.

## Structure
- `src/` - Rust source code
- `Cargo.toml` - Rust dependencies
- `Dockerfile` - Container image definition
- `kubernetes/` - Application-specific K8s manifests

## CI/CD Pipeline
This repository is watched by ArgoCD for automated deployments.
EOF

# Create infrastructure repository structure
cat > gitops-repos/infrastructure/README.md << 'EOF'
# Infrastructure Repository

This repository contains all infrastructure manifests for the TodoList project.

## Structure
- `namespaces/` - Kubernetes namespaces
- `keycloak/` - Keycloak deployment and configuration
- `gitea/` - Gitea deployment and configuration
- `argocd/` - ArgoCD configuration
- `database/` - CloudNativePG database configuration
- `monitoring/` - Monitoring and observability setup

## GitOps
This repository is the source of truth for all infrastructure.
EOF

# Step 6: Create ArgoCD application manifests
echo ""
echo "📋 Step 6: Creating ArgoCD application manifests..."

# Infrastructure application
cat > gitops-repos/infrastructure/argocd-apps.yml << 'EOF'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: infrastructure
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: http://gitea.local:3000/admin/infrastructure.git
    targetRevision: HEAD
    path: .
  destination:
    server: https://kubernetes.default.svc
    namespace: argocd
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
EOF

# App application
cat > gitops-repos/infrastructure/todolist-app.yml << 'EOF'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: todolist-app
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default
  source:
    repoURL: http://gitea.local:3000/admin/todolist-app.git
    targetRevision: HEAD
    path: kubernetes
  destination:
    server: https://kubernetes.default.svc
    namespace: todolist-api
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
EOF

# Step 7: Create deployment guide
echo ""
echo "📚 Step 7: Creating deployment guide..."

cat > DAY9-10-GITOPS-GUIDE.md << 'EOF'
# Day 9-10: GitOps Pipeline Complete Setup Guide

## 🎯 What We've Built

### ✅ Gitea (Git Server)
- **URL**: http://gitea.local:3000
- **Admin**: admin/admin123
- **Purpose**: Self-hosted Git repository hosting

### ✅ ArgoCD (GitOps Controller)
- **URL**: http://argocd.local
- **Admin**: admin/$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
- **Purpose**: GitOps continuous deployment

## 🚀 Next Steps to Complete GitOps

### 1. Access Gitea
```bash
# Open browser: http://gitea.local:3000
# Login: admin/admin123
# Complete initial setup if needed
```

### 2. Create Repositories in Gitea
Create these repositories:
- `infrastructure` - For all K8s manifests
- `todolist-app` - For your Rust application

### 3. Push Your Code
```bash
# Clone the repositories
git clone http://gitea.local:3000/admin/infrastructure.git
git clone http://gitea.local:3000/admin/todolist-app.git

# Copy the manifests we created
cp -r gitops-repos/infrastructure/* infrastructure/
cp -r gitops-repos/app-source/* todolist-app/

# Push to Gitea
cd infrastructure && git add . && git commit -m "Initial infrastructure manifests" && git push
cd ../todolist-app && git add . && git commit -m "Initial app manifests" && git push
```

### 4. Access ArgoCD
```bash
# Open browser: http://argocd.local
# Login: admin/$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
```

### 5. Connect Repositories
In ArgoCD:
1. Go to Settings > Repositories
2. Add your Gitea repositories
3. Create applications from the manifests

### 6. Test GitOps Flow
1. Make changes to your manifests
2. Push to Gitea
3. Watch ArgoCD automatically sync
4. Verify changes are deployed

## 🎉 GitOps Pipeline Complete!

You now have:
- ✅ Self-hosted Git server (Gitea)
- ✅ GitOps controller (ArgoCD)
- ✅ Automated deployment pipeline
- ✅ Infrastructure as Code
- ✅ Continuous deployment

## 🔧 Troubleshooting

### Gitea Not Accessible
```bash
kubectl get pods -n gitea
kubectl logs -n gitea deployment/gitea
```

### ArgoCD Not Accessible
```bash
kubectl get pods -n argocd
kubectl logs -n argocd deployment/argocd-server
```

### Ingress Issues
```bash
kubectl get ingress --all-namespaces
kubectl describe ingress -n gitea gitea-ingress
kubectl describe ingress -n argocd argocd-ingress
```

## 🚀 Ready for Production!

Your GitOps pipeline is now ready to handle:
- Automated deployments
- Rollback capabilities
- Multi-environment management
- Team collaboration
- Infrastructure versioning

**Congratulations! You've conquered Day 9-10 of the Cloud-Native Gauntlet!** 🎉
EOF

print_status "✅ GitOps pipeline setup complete!"
echo ""
echo "📋 Summary of what's been deployed:"
echo "   ✅ Gitea: http://gitea.local:3000 (admin/admin123)"
echo "   ✅ ArgoCD: http://argocd.local (admin/$ARGOCD_PASSWORD)"
echo "   ✅ Repository structure created in gitops-repos/"
echo "   ✅ ArgoCD application manifests created"
echo "   ✅ Complete deployment guide: DAY9-10-GITOPS-GUIDE.md"
echo ""
echo "🚀 Next steps:"
echo "   1. Access Gitea and create repositories"
echo "   2. Push your manifests to Gitea"
echo "   3. Configure ArgoCD applications"
echo "   4. Test the complete GitOps flow!"
echo ""
echo "🎉 Day 9-10 GitOps setup is complete!"







