#!/usr/bin/env bash
set -euo pipefail

echo "🚀 Cloud-Native Gauntlet: Deploy All Pods"
echo "========================================="
echo ""
echo "This script will deploy your entire Cloud-Native stack in the correct order:"
echo "  1. Infrastructure (VMs + K3s)"
echo "  2. Database (PostgreSQL via CNPG)"
echo "  3. Identity (Keycloak)"
echo "  4. Git Server (Gitea with persistent storage)"
echo "  5. GitOps (ArgoCD)"
echo "  6. Service Mesh (Day 11 - to be implemented)"
echo "  7. Application (Rust TodoList API)"
echo ""

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

wait_for_pods() {
    local namespace="$1"
    local timeout="${2:-300}"
    
    log_info "Waiting for pods in namespace '$namespace' to be ready..."
    
    if kubectl wait --for=condition=Ready pods --all -n "$namespace" --timeout="${timeout}s" 2>/dev/null; then
        log_success "All pods in namespace '$namespace' are ready!"
    else
        log_warning "Some pods in namespace '$namespace' may not be ready yet. Continuing..."
        kubectl get pods -n "$namespace" || true
    fi
}

check_script_exists() {
    local script_path="$1"
    local script_name="$2"
    
    if [ -f "$script_path" ]; then
        log_info "Found $script_name: $script_path"
        return 0
    else
        log_warning "$script_name not found: $script_path"
        return 1
    fi
}

run_script() {
    local script_path="$1"
    local script_name="$2"
    
    if check_script_exists "$script_path" "$script_name"; then
        log_info "🚀 Running $script_name..."
        chmod +x "$script_path"
        
        if "$script_path"; then
            log_success "$script_name completed successfully!"
            return 0
        else
            log_error "$script_name failed!"
            return 1
        fi
    else
        log_warning "Skipping $script_name (not found)"
        return 1
    fi
}

# Check prerequisites
log_info "Checking prerequisites..."

MISSING_TOOLS=()
command -v kubectl >/dev/null 2>&1 || MISSING_TOOLS+=("kubectl")
command -v multipass >/dev/null 2>&1 || MISSING_TOOLS+=("multipass")
command -v terraform >/dev/null 2>&1 || MISSING_TOOLS+=("terraform")
command -v ansible >/dev/null 2>&1 || MISSING_TOOLS+=("ansible")

if [ ${#MISSING_TOOLS[@]} -ne 0 ]; then
    log_error "Missing required tools: ${MISSING_TOOLS[*]}"
    echo ""
    echo "Please install the missing tools and run this script again."
    exit 1
fi

log_success "All prerequisites are installed!"
echo ""

# Confirm deployment
read -p "🤔 Do you want to deploy the entire Cloud-Native Gauntlet stack? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled. You can run individual scripts manually:"
    echo "  - ./bootstrap.sh (infrastructure)"
    echo "  - ./deploy-keycloak.sh (identity)"
    echo "  - ./deploy-gitea.sh (git server)"
    echo "  - ./deploy-argocd.sh (gitops)"
    echo "  - Service mesh will be implemented in Day 11"
    exit 0
fi

echo ""
log_info "🏗️  Starting deployment sequence..."
echo ""

# Change to script directory
cd "$SCRIPT_DIR"

# Step 1: Bootstrap Infrastructure (VMs + K3s + Database)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 1: Infrastructure Bootstrap (VMs + K3s + PostgreSQL)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./bootstrap.sh" "Infrastructure Bootstrap"; then
    log_success "Infrastructure is ready!"
    
    # Wait for K3s to be fully ready
    log_info "Waiting for K3s cluster to be ready..."
    sleep 30
    
    # Check cluster status
    if kubectl get nodes >/dev/null 2>&1; then
        log_success "K3s cluster is accessible!"
        kubectl get nodes
    else
        log_error "K3s cluster is not accessible!"
        exit 1
    fi
else
    log_error "Infrastructure bootstrap failed!"
    exit 1
fi

echo ""

# Step 2: Deploy Keycloak (Identity Management)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 2: Keycloak Identity Management"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./deploy-keycloak.sh" "Keycloak Deployment"; then
    wait_for_pods "keycloak" 300
    log_success "Keycloak is deployed!"
else
    log_warning "Keycloak deployment script not found or failed. Continuing..."
fi

echo ""

# Step 3: Deploy Gitea (Git Server with Persistent Storage)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 3: Gitea Git Server (with Persistent Storage Fix)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# First deploy Gitea
if run_script "./deploy-gitea.sh" "Gitea Deployment"; then
    log_success "Gitea deployed!"
else
    log_warning "Gitea deployment script not found or failed. Continuing..."
fi

# Then apply the persistent storage fix
if run_script "./fix-gitea-persistent-storage.sh" "Gitea Persistent Storage Fix"; then
    log_success "Gitea persistent storage is configured!"
    wait_for_pods "gitea" 300
else
    log_warning "Gitea persistent storage fix not found or failed. Continuing..."
fi

echo ""

# Step 4: Deploy ArgoCD (GitOps Controller)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 4: ArgoCD GitOps Controller"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./deploy-argocd.sh" "ArgoCD Deployment"; then
    wait_for_pods "argocd" 300
    log_success "ArgoCD is deployed!"
else
    log_warning "ArgoCD deployment script not found or failed. Continuing..."
fi

echo ""

# Step 5: Setup GitOps Pipeline
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 5: GitOps Pipeline Setup"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./setup-gitops-pipeline.sh" "GitOps Pipeline Setup"; then
    log_success "GitOps pipeline is configured!"
else
    log_warning "GitOps pipeline setup script not found or failed. Continuing..."
fi

echo ""

# Step 6: Service Mesh (Linkerd) - Skipped for Day 11 rebuild
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 6: Service Mesh (Linkerd) - Skipped"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "Service mesh will be implemented in Day 11 according to project requirements"

echo ""

# Step 7: Setup Keycloak Realm and Test Authentication
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 7: Keycloak Realm Setup and Authentication Test"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./setup-keycloak-realm.sh" "Keycloak Realm Setup"; then
    log_success "Keycloak realm and authentication are configured!"
else
    log_warning "Keycloak realm setup script not found or failed. Continuing..."
fi

echo ""

# Step 8: Build and Push Application to Local Registry
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "STEP 8: Build and Push Application"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if run_script "./push_to_local_registry.sh" "Application Build and Push"; then
    log_success "Application is built and pushed to local registry!"
else
    log_warning "Application build script not found or failed. Continuing..."
fi

echo ""

# Final Status Check
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "FINAL STATUS: Checking All Deployments"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

echo ""
log_info "🔍 Cluster Overview:"
kubectl get nodes -o wide || true
echo ""

log_info "📦 All Pods Status:"
kubectl get pods --all-namespaces -o wide || true
echo ""

log_info "🌐 All Services:"
kubectl get services --all-namespaces || true
echo ""

log_info "📊 All Ingresses:"
kubectl get ingress --all-namespaces || true
echo ""

# Check specific services
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
log_info "🎯 Service Health Checks"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test API health endpoint
if curl -s http://todolist-api.local/api/health >/dev/null 2>&1; then
    log_success "TodoList API is responding!"
else
    log_warning "TodoList API may not be ready yet"
fi

# Check Keycloak
if curl -s http://keycloak.local/realms/master >/dev/null 2>&1; then
    log_success "Keycloak is responding!"
else
    log_warning "Keycloak may not be ready yet"
fi

# Check Gitea
if curl -s http://gitea.local >/dev/null 2>&1; then
    log_success "Gitea is responding!"
else
    log_warning "Gitea may not be ready yet"
fi

# Check ArgoCD
if curl -s http://argocd.local >/dev/null 2>&1; then
    log_success "ArgoCD is responding!"
else
    log_warning "ArgoCD may not be ready yet"
fi

echo ""
echo "🎉 DEPLOYMENT COMPLETE!"
echo "======================"
echo ""
log_success "Your Cloud-Native Gauntlet stack is deployed!"
echo ""
echo "🌐 Access your services:"
echo "  - 📱 TodoList API: http://todolist-api.local/api/health"
echo "  - 🔐 Keycloak Admin: http://keycloak.local/admin (admin/admin)"
echo "  - 📁 Gitea: http://gitea.local (gitea/gitea123)"
echo "  - 🔄 ArgoCD: http://argocd.local (admin/admin)"
echo ""
echo "🧪 Test your system:"
echo "  - Test authentication: ./setup-keycloak-realm.sh"
echo "  - Check all pods: kubectl get pods --all-namespaces"
echo "  - View logs: kubectl logs -f deployment/todolist-api -n todolist"
echo ""
echo "📚 Documentation:"
echo "  - User Guide: $REPO_ROOT/docs/user-guide.md"
echo "  - Architecture: $REPO_ROOT/docs/architecture-diagram.md"
echo "  - GitOps Setup: $REPO_ROOT/docs/gitops-repository-organization.md"
echo ""
log_success "🏆 Congratulations! You've completed the Cloud-Native Gauntlet!"
echo ""
echo "May your pods stay Running, your services stay healthy, and your GitOps stay synced! 🚀"
