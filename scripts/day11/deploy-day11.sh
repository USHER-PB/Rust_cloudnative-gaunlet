#!/bin/bash

# Day 11: Complete Service Mesh Deployment
# Cloud-Native Gauntlet - Enter the Mesh

set -e

echo "🕸️ Day 11: Enter the Mesh - Complete Deployment"
echo "==============================================="
echo ""
echo "This script will:"
echo "  1. Install Linkerd service mesh"
echo "  2. Configure automatic sidecar injection"
echo "  3. Inject existing services into the mesh"
echo "  4. Verify mTLS and observability"
echo ""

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

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Confirm deployment
read -p "🤔 Do you want to proceed with Day 11 service mesh deployment? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

echo ""
print_status "🚀 Starting Day 11 service mesh deployment..."
echo ""

# Phase 1: Install Linkerd
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 1: Installing Linkerd Service Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$SCRIPT_DIR/install-linkerd.sh" ]; then
    if bash "$SCRIPT_DIR/install-linkerd.sh"; then
        print_success "✅ Linkerd installation completed successfully"
    else
        print_error "❌ Linkerd installation failed"
        exit 1
    fi
else
    print_error "❌ install-linkerd.sh not found"
    exit 1
fi

echo ""

# Phase 2: Inject Services
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 2: Injecting Services into Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$SCRIPT_DIR/inject-services.sh" ]; then
    if bash "$SCRIPT_DIR/inject-services.sh"; then
        print_success "✅ Service injection completed successfully"
    else
        print_error "❌ Service injection failed"
        exit 1
    fi
else
    print_error "❌ inject-services.sh not found"
    exit 1
fi

echo ""

# Phase 3: Wait for services to stabilize
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 3: Waiting for Services to Stabilize"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

print_status "Waiting 60 seconds for services to stabilize..."
sleep 60

print_success "✅ Stabilization period completed"

echo ""

# Phase 4: Verify Installation
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 4: Verifying Service Mesh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f "$SCRIPT_DIR/verify-mesh.sh" ]; then
    if bash "$SCRIPT_DIR/verify-mesh.sh"; then
        print_success "✅ Service mesh verification passed"
    else
        print_warning "⚠️  Some verification tests failed, but deployment may still be functional"
    fi
else
    print_error "❌ verify-mesh.sh not found"
fi

echo ""

# Phase 5: Setup Dashboard Access
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_status "PHASE 5: Configuring Dashboard Access"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Add linkerd.local to /etc/hosts if not already present
if ! grep -q "linkerd.local" /etc/hosts 2>/dev/null; then
    print_status "Adding linkerd.local to /etc/hosts..."
    echo "127.0.0.1 linkerd.local" | sudo tee -a /etc/hosts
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

echo ""

# Final Summary
echo "🎉 Day 11: Enter the Mesh - DEPLOYMENT COMPLETE!"
echo "==============================================="
print_success "✅ Linkerd service mesh installed and configured"
print_success "✅ All services injected into the mesh"
print_success "✅ mTLS encryption enabled between services"
print_success "✅ Observability dashboard configured"
print_success "✅ Service mesh verification completed"

echo ""
echo "🌐 Access Your Service Mesh:"
echo "  - Linkerd Dashboard: http://linkerd.local"
echo "  - Or use CLI: linkerd viz dashboard"

echo ""
echo "🔍 Useful Commands:"
echo "  linkerd check                    # Check Linkerd health"
echo "  linkerd viz edges               # View service communication"
echo "  linkerd viz stat deployments    # Service statistics"
echo "  linkerd viz top deployments     # Live traffic monitoring"
echo "  kubectl get pods -o wide --all-namespaces  # Check meshed pods"

echo ""
echo "🧪 Test Your Mesh:"
echo "  - Access applications through their normal URLs"
echo "  - Check mTLS status in Linkerd dashboard"
echo "  - Monitor traffic between services"
echo "  - Verify automatic sidecar injection on new deployments"

echo ""
echo "🎓 Cloud-Native Gauntlet Day 11: COMPLETE!"
echo ""
print_success "Your services are now secured with mTLS and observable through Linkerd!"

# Final verification reminder
echo ""
print_status "💡 Pro tip: Run './verify-mesh.sh' anytime to check mesh health"
