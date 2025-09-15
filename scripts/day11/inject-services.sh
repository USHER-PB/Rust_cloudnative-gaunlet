#!/bin/bash

# Day 11: Inject Services into Linkerd Mesh
# Cloud-Native Gauntlet - Enter the Mesh

set -e

echo "🔄 Day 11: Injecting Services into Linkerd Mesh"
echo "==============================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# Step 1: Verify Linkerd is installed
print_status "Step 1: Verifying Linkerd installation..."

if ! command -v linkerd &> /dev/null; then
    print_error "Linkerd CLI not found. Please run ./install-linkerd.sh first"
    exit 1
fi

if ! linkerd check &> /dev/null; then
    print_error "Linkerd is not properly installed. Please run ./install-linkerd.sh first"
    exit 1
fi

print_success "Linkerd is installed and healthy"

# Step 2: Annotate namespaces for automatic injection
print_status "Step 2: Configuring automatic sidecar injection..."

NAMESPACES=("todolist-api" "keycloak" "gitea" "argocd")

for namespace in "${NAMESPACES[@]}"; do
    print_status "Annotating namespace: $namespace"
    
    # Check if namespace exists
    if kubectl get namespace "$namespace" &> /dev/null; then
        # Annotate namespace for Linkerd injection
        kubectl annotate namespace "$namespace" linkerd.io/inject=enabled --overwrite
        print_success "✅ Namespace $namespace annotated for injection"
    else
        print_warning "⚠️  Namespace $namespace does not exist, skipping"
    fi
done

print_success "Namespace annotations completed"

# Step 3: Restart deployments to inject sidecars
print_status "Step 3: Restarting deployments to inject sidecars..."

# Define deployments to restart
DEPLOYMENTS=(
    "todolist-api/todolist-api-deployment"
    "keycloak/keycloak"
    "gitea/gitea"
    "argocd/argocd-server"
    "argocd/argocd-repo-server"
    "argocd/argocd-application-controller"
)

for deployment in "${DEPLOYMENTS[@]}"; do
    namespace=$(echo "$deployment" | cut -d'/' -f1)
    deploy_name=$(echo "$deployment" | cut -d'/' -f2)
    
    print_status "Restarting deployment: $deploy_name in namespace $namespace"
    
    # Check if deployment exists
    if kubectl get deployment "$deploy_name" -n "$namespace" &> /dev/null; then
        kubectl rollout restart deployment/"$deploy_name" -n "$namespace"
        print_success "✅ Restarted $deploy_name"
    else
        print_warning "⚠️  Deployment $deploy_name not found in namespace $namespace, skipping"
    fi
done

print_success "Deployment restarts initiated"

# Step 4: Wait for rollouts to complete
print_status "Step 4: Waiting for rollouts to complete..."

for deployment in "${DEPLOYMENTS[@]}"; do
    namespace=$(echo "$deployment" | cut -d'/' -f1)
    deploy_name=$(echo "$deployment" | cut -d'/' -f2)
    
    if kubectl get deployment "$deploy_name" -n "$namespace" &> /dev/null; then
        print_status "Waiting for $deploy_name rollout..."
        kubectl rollout status deployment/"$deploy_name" -n "$namespace" --timeout=300s
        print_success "✅ $deploy_name rollout completed"
    fi
done

print_success "All rollouts completed"

# Step 5: Verify sidecar injection
print_status "Step 5: Verifying sidecar injection..."

echo ""
echo "📊 Checking pods for Linkerd sidecars:"
echo "======================================"

for namespace in "${NAMESPACES[@]}"; do
    if kubectl get namespace "$namespace" &> /dev/null; then
        echo ""
        print_status "Pods in namespace: $namespace"
        kubectl get pods -n "$namespace" -o custom-columns="NAME:.metadata.name,READY:.status.containerStatuses[*].ready,CONTAINERS:.spec.containers[*].name" | grep -v "NAME"
        
        # Count meshed pods
        meshed_count=$(kubectl get pods -n "$namespace" -o jsonpath='{.items[*].metadata.annotations.linkerd\.io/proxy-version}' 2>/dev/null | wc -w)
        total_count=$(kubectl get pods -n "$namespace" --no-headers 2>/dev/null | wc -l)
        
        if [ "$meshed_count" -gt 0 ]; then
            print_success "✅ $meshed_count/$total_count pods meshed in $namespace"
        else
            print_warning "⚠️  No meshed pods found in $namespace"
        fi
    fi
done

# Step 6: Check mTLS status
print_status "Step 6: Checking mTLS status..."

echo ""
print_status "Service mesh edges (mTLS connections):"
if command -v linkerd &> /dev/null && linkerd viz check &> /dev/null; then
    linkerd viz edges || print_warning "No edges found yet (services may still be starting)"
else
    print_warning "Linkerd viz not available for edge checking"
fi

echo ""
echo "🎉 Day 11: Service Injection Complete!"
echo "====================================="
print_success "✅ Namespaces annotated for automatic injection"
print_success "✅ Deployments restarted with sidecars"
print_success "✅ Sidecar injection verified"

echo ""
echo "🔍 Next Steps:"
echo "1. Verify mesh functionality: ./verify-mesh.sh"
echo "2. Access Linkerd dashboard: linkerd viz dashboard"
echo "3. Check service communication: linkerd viz edges"

echo ""
echo "🌐 Useful Commands:"
echo "kubectl get pods -o wide --all-namespaces    # Check all pods"
echo "linkerd viz stat deployments                 # Check deployment stats"
echo "linkerd viz top deployments                  # Live traffic stats"

print_success "Day 11 Phase 2 (Service Injection) completed successfully!"
