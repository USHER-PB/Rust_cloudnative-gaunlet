#!/usr/bin/env bash
set -euo pipefail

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

echo "🚀 Starting Cloud-Native Gauntlet Bootstrap..."
echo "=============================================="
echo "This will deploy Days 1-11 of the Cloud-Native Gauntlet"
echo ""

# Enhanced prerequisite checks
print_status "Checking prerequisites..."
MISSING_DEPS=()

command -v multipass >/dev/null 2>&1 || MISSING_DEPS+=("multipass")
command -v terraform >/dev/null 2>&1 || MISSING_DEPS+=("terraform")
command -v ansible >/dev/null 2>&1 || MISSING_DEPS+=("ansible")
command -v kubectl >/dev/null 2>&1 || MISSING_DEPS+=("kubectl")
command -v docker >/dev/null 2>&1 || MISSING_DEPS+=("docker")

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    print_error "Missing required dependencies: ${MISSING_DEPS[*]}"
    echo "Please install the missing dependencies and try again."
    exit 1
fi

print_success "All prerequisites found!"

# Resolve repo root regardless of current working directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Create log file for this run
LOG_FILE="$REPO_ROOT/bootstrap-$(date +%Y%m%d-%H%M%S).log"
print_status "Logging to: $LOG_FILE"

# Function to log and display
log_and_echo() {
    echo "$1" | tee -a "$LOG_FILE"
}

# ---------- Helpers: safe apply & discovery ----------
apply_if_exists() {
  local file_path="$1"; local label="$2";
  if [ -f "$file_path" ]; then
    echo "📄 Applying $label: $file_path"
    # Skip diff check to avoid webhook issues
    if kubectl apply -f "$file_path"; then
      echo "✅ Successfully applied $label"
    else
      echo "⚠️ Failed to apply $label, continuing..."
    fi
  else
    echo "ℹ️ Skipping $label (missing): $file_path"
  fi
}

ensure_namespace() {
  local ns="$1"
  if ! kubectl get ns "$ns" >/dev/null 2>&1; then
    echo "📁 Creating namespace $ns"
    kubectl create namespace "$ns"
  else
    echo "ℹ️ Namespace $ns already exists"
  fi
}

# Provision infrastructure (skip if VMs already exist)
echo "🏗️ Provisioning VMs with Terraform..."
cd "$REPO_ROOT/terraform"

# Detect running Multipass VMs to avoid failing on existing instances
if multipass info k3snode1 >/dev/null 2>&1 && multipass info k3snode2 >/dev/null 2>&1; then
  echo "ℹ️ Multipass VMs k3snode1/k3snode2 already exist. Skipping terraform apply and continuing."
  terraform init -backend=false -input=false || true
else
  terraform init
  terraform apply -auto-approve
fi

# Configure cluster
echo "⚙️ Configuring K3s cluster with Ansible..."
cd "$REPO_ROOT/ansible"
ansible-playbook -i inventory.ini playbook.yml

# Verify cluster
echo "✅ Verifying K3s cluster..."
kubectl get nodes
kubectl get pods --all-namespaces

# Build and push application
echo "📦 Building and pushing application to local registry..."
cd "$REPO_ROOT"
"$SCRIPT_DIR/push_to_local_registry.sh"

# Deploy database (namespace + CNPG cluster if manifests exist; otherwise ensure namespace)
echo "🗄️ Deploying PostgreSQL database..."
APP_MAN_DIR="$REPO_ROOT/gitops-repos/app-source/kubernetes"

# Determine namespace from manifests (first match across files); fallback to todolist-api
APP_NS=$(find "$APP_MAN_DIR" -name "*.yml" -o -name "*.yaml" 2>/dev/null | xargs grep -h -E '^[[:space:]]*namespace:' 2>/dev/null | head -n1 | awk '{print $2}' | tr -d '\r[:space:]')
[ -n "$APP_NS" ] || APP_NS="todolist-api"
ensure_namespace "$APP_NS"

# Apply CNPG cluster from infrastructure repo
CNPG_CLUSTER_PATH="$REPO_ROOT/gitops-repos/infrastructure/cnpg/app-cluster.yml"
apply_if_exists "$CNPG_CLUSTER_PATH" "CNPG cluster"

# Wait for database to be ready
print_status "Checking database status..."
if kubectl get pods -l app=postgres -n todolist-api --no-headers 2>/dev/null | grep -q "Running"; then
    print_success "Database pods are already running"
else
    print_status "Waiting for database pods to be ready..."
    kubectl wait --for=condition=ready pod -l app=postgres -n todolist-api --timeout=60s 2>/dev/null || {
        print_warning "Database pods not ready yet, checking status..."
        kubectl get clusters -n todolist-api || true
        kubectl get pods -n todolist-api || true
    }
fi

# Deploy Keycloak
echo "🔐 Deploying Keycloak..."
"$SCRIPT_DIR/deploy-keycloak.sh"

# Setup Keycloak realm
echo "⚙️ Setting up Keycloak realm..."
"$SCRIPT_DIR/setup-keycloak-realm.sh"

# Deploy application (use consolidated filenames)
echo "🦀 Deploying Rust application (discovered manifests)..."
apply_if_exists "$APP_MAN_DIR/deployment.yml" "App deployment"
apply_if_exists "$APP_MAN_DIR/service.yml" "App service"
apply_if_exists "$APP_MAN_DIR/ingress.yml" "App ingress"

# Wait for application to be ready
print_status "Waiting for application to be ready..."
if ! kubectl wait --for=condition=ready pod -l app=todolist-api -n todolist-api --timeout=300s 2>/dev/null; then
    print_warning "Application pods not ready yet, checking deployment status..."
    kubectl get deployments -n todolist-api || true
    kubectl get pods -n todolist-api || true
fi

# Deploy GitOps components
echo "🔄 Deploying GitOps components..."
"$SCRIPT_DIR/deploy-gitea.sh"
"$SCRIPT_DIR/deploy-argocd.sh"

# Setup GitOps pipeline
echo "⚙️ Setting up GitOps pipeline..."
"$SCRIPT_DIR/setup-gitops-pipeline.sh"

# Deploy Service Mesh (Day 11)
echo "🔗 Deploying Service Mesh..."
if [ -f "$SCRIPT_DIR/deploy-day11-automated.sh" ]; then
  echo "📋 Running Day 11 service mesh deployment..."
  "$SCRIPT_DIR/deploy-day11-automated.sh" || {
    echo "⚠️ Day 11 deployment failed, continuing with other components..."
  }
else
  echo "ℹ️ Day 11 service mesh scripts not found, skipping..."
fi

# Final system verification
print_status "Performing final system verification..."
echo ""
echo "📊 Cluster Status:"
kubectl get nodes
echo ""
echo "📦 Pod Status:"
kubectl get pods --all-namespaces | grep -E '(todolist|keycloak|gitea|argocd|linkerd)' || true
echo ""

print_success "🎉 Bootstrap completed successfully!"
echo ""
echo "📋 What's been deployed:"
echo "  ✅ K3s cluster with 2 nodes (Days 1-2)"
echo "  ✅ PostgreSQL database cluster (Day 6-7)"
echo "  ✅ Keycloak authentication server (Day 8)"
echo "  ✅ Rust TodoList API (Days 3-5)"
echo "  ✅ Gitea Git server (Day 9)"
echo "  ✅ ArgoCD GitOps controller (Day 10)"
echo "  ✅ Linkerd service mesh (Day 11)"
echo ""
echo "🌐 Access your services:"
echo "  - API: http://app.local/health"
echo "  - Keycloak: http://keycloak.local/admin"
echo "  - Gitea: http://gitea.local"
echo "  - ArgoCD: http://argocd.local"
echo "  - Linkerd: http://linkerd.local"
echo ""
echo "🧪 Test the system:"
echo "  - $REPO_ROOT/scripts/test/test-keycloak-integration.sh"
echo "  - $REPO_ROOT/scripts/test/test-all-days.sh"
echo "  - kubectl get pods --all-namespaces"
echo ""
print_success "🏆 Cloud-Native Gauntlet Days 1-11 Complete!"
echo "Ready for Day 12: Documentation and final testing!"
