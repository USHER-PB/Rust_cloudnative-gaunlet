#!/bin/bash

# Deploy ArgoCD for Day 9-10: GitOps with ArgoCD
echo "🚀 Deploying ArgoCD for Day 9-10..."

# Apply namespace first
echo "📁 Creating ArgoCD namespace..."
kubectl apply -f kubernetes/argocd/argocd-namespace.yml

# Apply CRDs first
echo "📋 Applying ArgoCD CRDs..."
kubectl apply -f kubernetes/argocd/argocd-crds-min.yml

# Apply core components
echo "🏗️ Deploying ArgoCD core..."
kubectl apply -f kubernetes/argocd/argocd-core-min.yml

# Apply RBAC
echo "🔐 Applying ArgoCD RBAC..."
kubectl apply -f kubernetes/argocd/argocd-rbac.yml

# Apply ingress
echo "🌐 Creating ArgoCD ingress..."
kubectl apply -f kubernetes/argocd/argocd-ingress.yml

# Wait for deployment to be ready
echo "⏳ Waiting for ArgoCD to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# Check status
echo "📊 Checking ArgoCD status..."
kubectl get pods -n argocd
kubectl get svc -n argocd
kubectl get ingress -n argocd

echo "✅ ArgoCD deployment complete!"
echo "🌐 Access ArgoCD at: http://argocd.local"
echo "👤 Default admin password: admin"
echo ""
echo "Next steps:"
echo "1. Add argocd.local to your /etc/hosts file"
echo "2. Access ArgoCD admin console"
echo "3. Connect your Gitea repositories"
echo "4. Create GitOps applications"







