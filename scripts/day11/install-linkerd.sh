#!/bin/bash

# Day 11: Install Linkerd Service Mesh
# Cloud-Native Gauntlet - Enter the Mesh

set -e

echo "🕸️ Day 11: Installing Linkerd Service Mesh"
echo "=========================================="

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

# Step 1: Pre-flight checks
print_status "Step 1: Running pre-flight checks..."

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed or not in PATH"
    exit 1
fi

# Check if cluster is accessible
if ! kubectl cluster-info &> /dev/null; then
    print_error "Cannot access Kubernetes cluster"
    exit 1
fi

print_success "Kubernetes cluster is accessible"

# Step 2: Install Linkerd CLI
print_status "Step 2: Installing Linkerd CLI..."

# Check if linkerd CLI is already installed
if command -v linkerd &> /dev/null; then
    print_warning "Linkerd CLI already installed: $(linkerd version --client)"
else
    print_status "Downloading Linkerd CLI..."
    curl --proto '=https' --tlsv1.2 -sSfL https://run.linkerd.io/install | sh
    
    # Add to PATH for current session
    export PATH=$PATH:$HOME/.linkerd2/bin/
    
    print_success "Linkerd CLI installed successfully"
fi

# Verify CLI installation
if ! command -v linkerd &> /dev/null; then
    print_error "Linkerd CLI installation failed"
    exit 1
fi

print_success "Linkerd CLI version: $(linkerd version --client)"

# Step 3: Run Linkerd pre-checks
print_status "Step 3: Running Linkerd pre-installation checks..."

if linkerd check --pre; then
    print_success "Pre-installation checks passed"
else
    print_error "Pre-installation checks failed"
    exit 1
fi

# Step 4: Install Linkerd control plane
print_status "Step 4: Installing Linkerd control plane..."

# Generate and apply Linkerd control plane manifests
linkerd install --crds | kubectl apply -f -
linkerd install | kubectl apply -f -

print_success "Linkerd control plane installed"

# Step 5: Wait for control plane to be ready
print_status "Step 5: Waiting for Linkerd control plane to be ready..."

# Wait for linkerd namespace to be created
kubectl wait --for=condition=Ready --timeout=300s namespace/linkerd 2>/dev/null || true

# Wait for control plane pods to be ready
print_status "Waiting for control plane pods..."
kubectl wait --for=condition=Ready --timeout=300s pod -l linkerd.io/control-plane-ns=linkerd -n linkerd

print_success "Linkerd control plane is ready"

# Step 6: Verify installation
print_status "Step 6: Verifying Linkerd installation..."

if linkerd check; then
    print_success "Linkerd installation verification passed"
else
    print_error "Linkerd installation verification failed"
    exit 1
fi

# Step 7: Install Linkerd Viz (observability)
print_status "Step 7: Installing Linkerd Viz extension..."

linkerd viz install | kubectl apply -f -

print_status "Waiting for Linkerd Viz to be ready..."
kubectl wait --for=condition=Ready --timeout=300s pod -l linkerd.io/extension=viz -n linkerd-viz

print_success "Linkerd Viz installed successfully"

# Step 8: Verify complete installation
print_status "Step 8: Running final verification..."

if linkerd check && linkerd viz check; then
    print_success "Complete Linkerd installation verified"
else
    print_error "Installation verification failed"
    exit 1
fi

echo ""
echo "🎉 Day 11: Linkerd Service Mesh Installation Complete!"
echo "====================================================="
print_success "✅ Linkerd control plane installed and running"
print_success "✅ Linkerd Viz observability extension installed"
print_success "✅ All components verified and healthy"

echo ""
echo "🔍 Next Steps:"
echo "1. Inject services into the mesh: ./inject-services.sh"
echo "2. Verify mTLS and observability: ./verify-mesh.sh"
echo "3. Access Linkerd dashboard: linkerd viz dashboard"

echo ""
echo "🌐 Useful Commands:"
echo "linkerd check                    # Check Linkerd status"
echo "linkerd viz dashboard           # Open observability dashboard"
echo "linkerd viz edges               # View service communication"
echo "kubectl get pods -n linkerd     # Check control plane pods"

print_success "Day 11 Phase 1 (Installation) completed successfully!"
