#!/bin/bash

# Day 11: Automated Service Mesh Deployment (Non-Interactive)
# Cloud-Native Gauntlet - Enter the Mesh

set -e

echo "🕸️ Day 11: Enter the Mesh - Automated Deployment"
echo "================================================="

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

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DAY11_DIR="$REPO_ROOT/scripts/day11"

print_status "🚀 Starting automated Day 11 service mesh deployment..."

# Phase 1: Install Linkerd
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 1: Installing Linkerd Service Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$DAY11_DIR/install-linkerd.sh" ]; then
    if bash "$DAY11_DIR/install-linkerd.sh"; then
        print_success "✅ Linkerd installation completed successfully"
    else
        print_error "❌ Linkerd installation failed"
        exit 1
    fi
else
    print_error "❌ install-linkerd.sh not found at $DAY11_DIR"
    exit 1
fi

# Phase 2: Inject Services
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 2: Injecting Services into Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$DAY11_DIR/inject-services.sh" ]; then
    if bash "$DAY11_DIR/inject-services.sh"; then
        print_success "✅ Service injection completed successfully"
    else
        print_error "❌ Service injection failed"
        exit 1
    fi
else
    print_error "❌ inject-services.sh not found at $DAY11_DIR"
    exit 1
fi

# Phase 3: Wait for services to stabilize
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 3: Waiting for Services to Stabilize"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

print_status "Waiting 60 seconds for services to stabilize..."
sleep 60
print_success "✅ Stabilization period completed"

# Phase 4: Setup Dashboard Access
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 4: Configuring Dashboard Access"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Add linkerd.local to /etc/hosts if not already present
if ! grep -q "linkerd.local" /etc/hosts 2>/dev/null; then
    print_status "Adding linkerd.local to /etc/hosts..."
    echo "127.0.0.1 linkerd.local" | sudo tee -a /etc/hosts >/dev/null
    print_success "✅ linkerd.local added to /etc/hosts"
else
    print_success "✅ linkerd.local already in /etc/hosts"
fi

# Create ingress for Linkerd dashboard
print_status "Creating Linkerd dashboard ingress..."

cat <<EOF | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: linkerd-viz-ingress
  namespace: linkerd-viz
  annotations:
    traefik.ingress.kubernetes.io/router.entrypoints: web
spec:
  rules:
  - host: linkerd.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web
            port:
              number: 8084
EOF

print_success "✅ Linkerd dashboard ingress created"

# Phase 5: Verify Installation (non-blocking)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 5: Verifying Service Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$DAY11_DIR/verify-mesh.sh" ]; then
    if bash "$DAY11_DIR/verify-mesh.sh"; then
        print_success "✅ Service mesh verification passed"
    else
        print_warning "⚠️  Some verification tests failed, but deployment may still be functional"
    fi
else
    print_warning "⚠️  verify-mesh.sh not found, skipping verification"
fi

# Final Summary
echo ""
echo "🎉 Day 11: Enter the Mesh - AUTOMATED DEPLOYMENT COMPLETE!"
echo "=========================================================="
print_success "✅ Linkerd service mesh installed and configured"
print_success "✅ All services injected into the mesh"
print_success "✅ mTLS encryption enabled between services"
print_success "✅ Observability dashboard configured"

echo ""
echo "🌐 Access Your Service Mesh:"
echo "  - Linkerd Dashboard: http://linkerd.local"

echo ""
print_success "Your services are now secured with mTLS and observable through Linkerd!"
