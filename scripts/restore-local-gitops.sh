#!/bin/bash

# GitOps Pipeline Restoration Script for Local K3s
# This script restores your complete GitOps pipeline on the local K3s cluster

set -e

echo "🚀 Restoring GitOps Pipeline on Local K3s Cluster"
echo "=================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print status
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Configuration
PROJECT_ROOT="/home/usherking/projects/personal_project/Rust_cloudnative_project"
LOCALHOST_IP="127.0.0.1"

# Step 1: Verify K3s is running
print_status "Step 1: Verifying K3s cluster is ready..."
if ! kubectl get nodes | grep -q "Ready"; then
    print_error "K3s cluster is not ready. Please check the cluster status."
    exit 1
fi
print_success "K3s cluster is ready"

# Step 2: Create namespaces
print_status "Step 2: Creating namespaces..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace gitea --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace keycloak --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace todolist-api --dry-run=client -o yaml | kubectl apply -f -
print_success "Namespaces created"

# Step 3: Deploy ArgoCD
print_status "Step 3: Deploying ArgoCD..."
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
print_status "Waiting for ArgoCD to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# Expose ArgoCD server
kubectl patch svc argocd-server -n argocd -p '{"spec":{"type":"LoadBalancer"}}'
print_success "ArgoCD deployed and exposed"

# Step 4: Deploy Docker Registry (for local development)
print_status "Step 4: Deploying local Docker registry..."
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: docker-registry
  namespace: kube-system
spec:
  replicas: 1
  selector:
    matchLabels:
      app: docker-registry
  template:
    metadata:
      labels:
        app: docker-registry
    spec:
      containers:
      - name: registry
        image: registry:2
        ports:
        - containerPort: 5000
        env:
        - name: REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY
          value: /var/lib/registry
        volumeMounts:
        - name: registry-storage
          mountPath: /var/lib/registry
      volumes:
      - name: registry-storage
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: docker-registry
  namespace: kube-system
spec:
  selector:
    app: docker-registry
  ports:
  - port: 5000
    targetPort: 5000
  type: LoadBalancer
EOF
print_success "Docker registry deployed"

# Step 5: Deploy Gitea
print_status "Step 5: Deploying Gitea..."
cd "$PROJECT_ROOT"

# Update Gitea deployment for local cluster
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: gitea-pvc
  namespace: gitea
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gitea
  namespace: gitea
spec:
  replicas: 1
  selector:
    matchLabels:
      app: gitea
  template:
    metadata:
      labels:
        app: gitea
    spec:
      containers:
      - name: gitea
        image: gitea/gitea:1.22.0
        ports:
        - containerPort: 3000
        - containerPort: 22
        env:
        - name: GITEA__server__ROOT_URL
          value: "http://localhost:3000/"
        - name: GITEA__server__DOMAIN
          value: "localhost"
        - name: GITEA__server__HTTP_PORT
          value: "3000"
        volumeMounts:
        - name: gitea-data
          mountPath: /data
        resources:
          requests:
            memory: "256Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
      volumes:
      - name: gitea-data
        persistentVolumeClaim:
          claimName: gitea-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: gitea
  namespace: gitea
spec:
  selector:
    app: gitea
  ports:
  - name: http
    port: 3000
    targetPort: 3000
  - name: ssh
    port: 22
    targetPort: 22
  type: LoadBalancer
EOF

print_success "Gitea deployed"

# Step 6: Deploy Database (CloudNativePG)
print_status "Step 6: Deploying CloudNativePG operator..."
kubectl apply -f https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-1.23/releases/cnpg-1.23.0.yaml

# Wait for operator to be ready
kubectl wait --for=condition=available --timeout=300s deployment/cnpg-controller-manager -n cnpg-system

# Deploy database cluster
cat <<EOF | kubectl apply -f -
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: todolist-api-db-cluster
  namespace: todolist-api
spec:
  instances: 1
  postgresql:
    parameters:
      max_connections: "200"
      shared_buffers: "256MB"
      effective_cache_size: "1GB"
  bootstrap:
    initdb:
      database: todolist_api
      owner: todolist_api
      secret:
        name: todolist-api-db-cluster-app
  storage:
    size: 1Gi
EOF

print_success "Database deployed"

# Step 7: Wait for services to be ready
print_status "Step 7: Waiting for services to be ready..."
print_status "Waiting for Gitea to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/gitea -n gitea

print_status "Waiting for database to be ready..."
kubectl wait --for=condition=Ready --timeout=300s cluster/todolist-api-db-cluster -n todolist-api

# Step 8: Get service information
print_status "Step 8: Getting service access information..."

GITEA_PORT=$(kubectl get svc gitea -n gitea -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "3000")
ARGOCD_PORT=$(kubectl get svc argocd-server -n argocd -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "80")
REGISTRY_PORT=$(kubectl get svc docker-registry -n kube-system -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "5000")

# Step 9: Update /etc/hosts for local access
print_status "Step 9: Updating /etc/hosts for local access..."
print_warning "You may need to manually add these entries to /etc/hosts:"
echo "127.0.0.1 gitea.local"
echo "127.0.0.1 argocd.local"
echo "127.0.0.1 registry.local"

# Step 10: Display access information
echo ""
echo "🎉 GitOps Pipeline Restoration Complete!"
echo "========================================"
print_success "✅ K3s cluster running locally"
print_success "✅ ArgoCD deployed"
print_success "✅ Gitea deployed"
print_success "✅ Docker registry deployed"
print_success "✅ Database (CloudNativePG) deployed"

echo ""
echo "🌐 Service Access Information:"
echo "------------------------------"
echo "• Gitea: http://localhost:$GITEA_PORT"
echo "• ArgoCD: http://localhost:$ARGOCD_PORT"
echo "• Docker Registry: http://localhost:$REGISTRY_PORT"

echo ""
echo "🔑 Next Steps:"
echo "1. Access Gitea at http://localhost:$GITEA_PORT and complete setup"
echo "2. Create repositories: app-source and infrastructure"
echo "3. Push your code to the new repositories"
echo "4. Configure ArgoCD applications"
echo "5. Test the GitOps pipeline"

echo ""
echo "📋 Useful Commands:"
echo "kubectl get pods -A                    # Check all pods"
echo "kubectl get svc -A                     # Check all services"
echo "kubectl port-forward -n gitea svc/gitea 3000:3000    # Access Gitea"
echo "kubectl port-forward -n argocd svc/argocd-server 8080:80  # Access ArgoCD"

print_status "GitOps restoration completed successfully!"
