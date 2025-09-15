#!/bin/bash

# Deploy Gitea for Day 9-10: GitOps with Gitea and ArgoCD
echo "🚀 Deploying Gitea for Day 9-10..."

# Apply namespace first
echo "📁 Creating Gitea namespace..."
kubectl apply -f kubernetes/gitea/gitea-namespace.yml

# Apply deployment
echo "🏗️ Deploying Gitea..."
kubectl apply -f kubernetes/gitea/gitea-deployment.yml

# Apply ingress
echo "🌐 Creating Gitea ingress..."
kubectl apply -f kubernetes/gitea/gitea-ingress.yml

# Wait for deployment to be ready
echo "⏳ Waiting for Gitea to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/gitea -n gitea

# Check status
echo "📊 Checking Gitea status..."
kubectl get pods -n gitea
kubectl get svc -n gitea
kubectl get ingress -n gitea

echo "✅ Gitea deployment complete!"
echo "🌐 Access Gitea at: http://gitea.local"
echo "👤 Admin credentials: admin / admin123"
echo ""
echo "Next steps:"
echo "1. Add gitea.local to your /etc/hosts file"
echo "2. Access Gitea admin console"
echo "3. Create repositories for your app and infrastructure"
echo "4. Deploy ArgoCD for GitOps automation"







