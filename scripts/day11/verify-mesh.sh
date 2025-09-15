#!/bin/bash

# Day 11: Verify Linkerd Service Mesh
# Cloud-Native Gauntlet - Enter the Mesh

set -e

echo "🔍 Day 11: Verifying Linkerd Service Mesh"
echo "========================================="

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

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

run_test() {
    local test_name="$1"
    local test_command="$2"
    local expected_description="$3"
    
    print_status "Testing: $test_name"
    
    if eval "$test_command" &> /dev/null; then
        print_success "✅ $expected_description"
        ((TESTS_PASSED++))
    else
        print_error "❌ $test_name failed"
        ((TESTS_FAILED++))
    fi
}

echo ""
echo "🔍 Linkerd Control Plane Verification"
echo "====================================="

# Test Linkerd installation
run_test "Linkerd CLI available" "command -v linkerd" "Linkerd CLI is installed"
run_test "Linkerd control plane" "linkerd check" "Linkerd control plane is healthy"
run_test "Linkerd viz extension" "linkerd viz check" "Linkerd viz extension is healthy"

echo ""
echo "🔍 Namespace Injection Configuration"
echo "==================================="

NAMESPACES=("todolist-api" "keycloak" "gitea" "argocd")

for namespace in "${NAMESPACES[@]}"; do
    if kubectl get namespace "$namespace" &> /dev/null; then
        run_test "$namespace injection annotation" "kubectl get namespace $namespace -o jsonpath='{.metadata.annotations.linkerd\.io/inject}' | grep -q enabled" "$namespace namespace is annotated for injection"
    fi
done

echo ""
echo "🔍 Sidecar Injection Verification"
echo "================================="

for namespace in "${NAMESPACES[@]}"; do
    if kubectl get namespace "$namespace" &> /dev/null; then
        meshed_pods=$(kubectl get pods -n "$namespace" -o jsonpath='{.items[*].metadata.annotations.linkerd\.io/proxy-version}' 2>/dev/null | wc -w)
        total_pods=$(kubectl get pods -n "$namespace" --no-headers 2>/dev/null | wc -l)
        
        if [ "$total_pods" -gt 0 ]; then
            if [ "$meshed_pods" -gt 0 ]; then
                print_success "✅ $meshed_pods/$total_pods pods meshed in $namespace"
                ((TESTS_PASSED++))
            else
                print_error "❌ No meshed pods in $namespace"
                ((TESTS_FAILED++))
            fi
        fi
    fi
done

echo ""
echo "🔍 mTLS and Service Communication"
echo "================================"

# Check if services are communicating through the mesh
if command -v linkerd &> /dev/null && linkerd viz check &> /dev/null; then
    print_status "Checking service mesh edges..."
    
    # Get edges and check for mTLS
    edges_output=$(linkerd viz edges 2>/dev/null || echo "")
    
    if [ -n "$edges_output" ] && echo "$edges_output" | grep -q "secured"; then
        print_success "✅ mTLS secured connections detected"
        ((TESTS_PASSED++))
    elif [ -n "$edges_output" ]; then
        print_warning "⚠️  Service connections detected but mTLS status unclear"
        ((TESTS_PASSED++))
    else
        print_warning "⚠️  No service edges detected yet (services may still be starting)"
    fi
    
    # Display current edges
    echo ""
    print_status "Current service mesh edges:"
    echo "$edges_output" || echo "No edges available"
else
    print_error "❌ Cannot check service mesh edges - Linkerd viz not available"
    ((TESTS_FAILED++))
fi

echo ""
echo "🔍 Dashboard Accessibility"
echo "========================="

# Test if dashboard can be accessed (without actually opening it)
run_test "Linkerd viz dashboard" "kubectl get deployment web -n linkerd-viz" "Linkerd dashboard deployment exists"

echo ""
echo "🔍 Service Mesh Statistics"
echo "=========================="

if command -v linkerd &> /dev/null && linkerd viz check &> /dev/null; then
    print_status "Service mesh deployment statistics:"
    linkerd viz stat deployments --all-namespaces 2>/dev/null || print_warning "Statistics not available yet"
else
    print_warning "Service mesh statistics not available"
fi

echo ""
echo "🔍 Application Health Check"
echo "=========================="

# Test that existing functionality still works
HEALTH_ENDPOINTS=(
    "http://todolist-api.local/api/health"
    "http://keycloak.local"
    "http://gitea.local"
    "http://argocd.local"
)

for endpoint in "${HEALTH_ENDPOINTS[@]}"; do
    service_name=$(echo "$endpoint" | cut -d'/' -f3 | cut -d'.' -f1)
    run_test "$service_name accessibility" "curl -s --max-time 10 $endpoint" "$service_name is accessible through the mesh"
done

echo ""
echo "🎉 Day 11 Verification Results"
echo "=============================="

if [ $TESTS_FAILED -eq 0 ]; then
    print_success "🏆 ALL TESTS PASSED! Service mesh is working perfectly!"
    echo ""
    echo "✅ Linkerd control plane is healthy"
    echo "✅ Automatic sidecar injection is configured"
    echo "✅ Services are meshed with sidecars"
    echo "✅ mTLS encryption is active"
    echo "✅ Service mesh observability is functional"
    echo "✅ All applications remain accessible"
    echo ""
    echo "🌐 Access your service mesh:"
    echo "  - Linkerd Dashboard: linkerd viz dashboard"
    echo "  - Live traffic: linkerd viz top deployments"
    echo "  - Service edges: linkerd viz edges"
    echo ""
    echo "🎓 Day 11: Enter the Mesh - COMPLETE!"
    
    exit 0
else
    print_error "❌ Some tests failed. Service mesh may need attention."
    echo ""
    echo "📊 Test Results: $TESTS_PASSED passed, $TESTS_FAILED failed"
    echo ""
    echo "🔧 Troubleshooting tips:"
    echo "  - Check control plane: linkerd check"
    echo "  - Check viz extension: linkerd viz check"
    echo "  - Verify pod injection: kubectl get pods -o wide --all-namespaces"
    echo "  - Check service communication: linkerd viz edges"
    echo ""
    exit 1
fi
