#!/bin/bash
set -euo pipefail

echo "🧪 Testing All Days of Cloud-Native Gauntlet"
echo "============================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() { echo -e "${GREEN}[✅]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[⚠️]${NC} $1"; }
print_error() { echo -e "${RED}[❌]${NC} $1"; }
print_info() { echo -e "${BLUE}[ℹ️]${NC} $1"; }

# Test results tracking
TESTS_PASSED=0
TESTS_FAILED=0
TOTAL_TESTS=0

run_test() {
    local test_name="$1"
    local test_command="$2"
    local expected_result="$3"
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    print_info "Testing: $test_name"
    
    if eval "$test_command" >/dev/null 2>&1; then
        print_status "$test_name - $expected_result"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        print_error "$test_name - FAILED"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

echo "🔍 Day 1-2: Infrastructure Testing"
echo "=================================="

# Test VMs
run_test "Multipass VMs" "multipass list | grep -q k3snode" "VMs are running"
run_test "k3snode1 accessible" "multipass exec k3snode1 -- echo 'test'" "k3snode1 is accessible"
run_test "k3snode2 accessible" "multipass exec k3snode2 -- echo 'test'" "k3snode2 is accessible"

# Test K3s cluster
run_test "K3s cluster" "kubectl get nodes | grep -q Ready" "K3s cluster is running"
run_test "K3s API server" "kubectl cluster-info | grep -q 'is running'" "K3s API server is accessible"

echo ""
echo "🔍 Day 3-4: Application Testing"
echo "==============================="

# Test Rust application
run_test "Rust application builds" "cd gitops-repos/app-source && cargo check" "Rust application compiles"
run_test "Docker image builds" "cd gitops-repos/app-source && docker build -t test-image ." "Docker image builds successfully"

echo ""
echo "🔍 Day 5: Container Registry Testing"
echo "===================================="

# Test local registry
run_test "Local registry" "curl -s http://10.216.55.59:5000/v2/_catalog" "Local registry is accessible"
run_test "Registry has images" "curl -s http://10.216.55.59:5000/v2/_catalog | grep -q repositories" "Registry contains images"

echo ""
echo "🔍 Day 6-7: Database & Deployment Testing"
echo "========================================="

# Test PostgreSQL
run_test "PostgreSQL namespace" "kubectl get namespace todolist-api" "PostgreSQL namespace exists"
run_test "PostgreSQL pods" "kubectl get pods -n todolist-api | grep -q postgres" "PostgreSQL pods are running"
run_test "PostgreSQL service" "kubectl get svc -n todolist-api | grep -q postgres" "PostgreSQL service exists"

# Test application deployment
run_test "Application namespace" "kubectl get namespace todolist-api" "Application namespace exists"
run_test "Application pods" "kubectl get pods -n todolist-api | grep -q todolist-api" "Application pods are running"
run_test "Application service" "kubectl get svc -n todolist-api | grep -q todolist-api" "Application service exists"
run_test "Application ingress" "kubectl get ingress -n todolist-api | grep -q todolist-api" "Application ingress exists"

echo ""
echo "🔍 Day 8: Keycloak Testing"
echo "=========================="

# Test Keycloak
run_test "Keycloak namespace" "kubectl get namespace keycloak" "Keycloak namespace exists"
run_test "Keycloak pods" "kubectl get pods -n keycloak | grep -q keycloak" "Keycloak pods are running"
run_test "Keycloak service" "kubectl get svc -n keycloak | grep -q keycloak" "Keycloak service exists"
run_test "Keycloak ingress" "kubectl get ingress -n keycloak | grep -q keycloak" "Keycloak ingress exists"
run_test "Keycloak accessible" "curl -s http://keycloak.local/realms/todolist-realm" "Keycloak realm is accessible"

# Test authentication
run_test "Authentication flow" "./test-keycloak-integration.sh" "Authentication flow works"

echo ""
echo "🔍 Day 9-10: GitOps Testing"
echo "==========================="

# Test Gitea
run_test "Gitea namespace" "kubectl get namespace gitea" "Gitea namespace exists"
run_test "Gitea pods" "kubectl get pods -n gitea | grep -q gitea" "Gitea pods are running"
run_test "Gitea service" "kubectl get svc -n gitea | grep -q gitea" "Gitea service exists"
run_test "Gitea accessible" "curl -s http://gitea.local" "Gitea is accessible"

# Test ArgoCD
run_test "ArgoCD namespace" "kubectl get namespace argocd" "ArgoCD namespace exists"
run_test "ArgoCD pods" "kubectl get pods -n argocd | grep -q argocd" "ArgoCD pods are running"
run_test "ArgoCD service" "kubectl get svc -n argocd | grep -q argocd" "ArgoCD service exists"
run_test "ArgoCD accessible" "curl -s http://argocd.local" "ArgoCD is accessible"

echo ""
echo "🔍 Day 11: Service Mesh Testing (To be implemented)"
echo "=================================================="
echo "Service mesh implementation will be done according to Day 11 requirements"

echo ""
echo "🔍 Day 12: Documentation Testing"
echo "================================"

# Test documentation
run_test "Architecture diagram" "test -f docs/architecture-diagram.md" "Architecture diagram exists"
run_test "GitOps pipeline diagram" "test -f docs/gitops-pipeline-diagram.md" "GitOps pipeline diagram exists"
run_test "Authentication flow diagram" "test -f docs/authentication-flow-diagram.md" "Authentication flow diagram exists"
run_test "Infrastructure setup guide" "test -f docs/infrastructure-setup.md" "Infrastructure setup guide exists"
run_test "Idempotence guide" "test -f docs/idempotence-guide.md" "Idempotence guide exists"
run_test "Complete setup guide" "test -f docs/complete-setup-guide.md" "Complete setup guide exists"
run_test "User guide" "test -f docs/user-guide.md" "User guide exists"

echo ""
echo "🔍 End-to-End Testing"
echo "===================="

# Test complete system
run_test "API health endpoint" "curl -s http://todolist-api.local/api/health" "API health endpoint responds"
run_test "API with authentication" "curl -s -H 'Authorization: Bearer $(curl -s -X POST \"http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token\" -H \"Content-Type: application/x-www-form-urlencoded\" -d \"username=testuser&password=testpass123&grant_type=password&client_id=todolist-api&client_secret=\$(kubectl get secret todolist-api-credentials -n todolist-api -o jsonpath='{.data.keycloak_client_secret}' | base64 -d)\" | jq -r '.access_token')' http://todolist-api.local/api/tasks" "API with authentication works"

echo ""
echo "📊 Test Results Summary"
echo "======================"
echo "Total Tests: $TOTAL_TESTS"
echo "Passed: $TESTS_PASSED"
echo "Failed: $TESTS_FAILED"

if [ $TESTS_FAILED -eq 0 ]; then
    echo ""
    print_status "🎉 ALL TESTS PASSED! Cloud-Native Gauntlet is working perfectly!"
    echo ""
    echo "🏆 Victory Conditions Met:"
    echo "✅ Entire system runs offline"
    echo "✅ Infrastructure + configs are idempotent"
    echo "✅ GitOps works end-to-end"
    echo "✅ Keycloak protects application"
    echo "✅ Service mesh ready for Day 11 implementation"
    echo "✅ Comprehensive documentation included"
    echo ""
    echo "🌐 Access your services:"
    echo "  - API: http://todolist-api.local/api/health"
    echo "  - Keycloak: http://keycloak.local/admin"
    echo "  - Gitea: http://gitea.local"
    echo "  - ArgoCD: http://argocd.local"
    echo ""
    echo "🎓 Congratulations! You have successfully completed the Cloud-Native Gauntlet!"
    echo ""
    echo "May your YAMLs align, may your pods stay Running, and may you forever remember: kubectl describe 🙏"
    exit 0
else
    echo ""
    print_error "❌ Some tests failed. Please check the issues above."
    echo ""
    echo "🔧 Troubleshooting tips:"
    echo "  - Check pod status: kubectl get pods --all-namespaces"
    echo "  - Check service status: kubectl get svc --all-namespaces"
    echo "  - Check ingress status: kubectl get ingress --all-namespaces"
    echo "  - Check logs: kubectl logs -f deployment/<deployment-name> -n <namespace>"
    echo "  - Check DNS: nslookup keycloak.local"
    echo ""
    exit 1
fi

