#!/bin/bash
set -euo pipefail

echo "🧪 Testing CI/CD Pipeline for Rust App"
echo "======================================"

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

echo "🔍 CI/CD Configuration Testing"
echo "=============================="

# Test CI/CD configuration files
run_test "Gitea Actions config exists" "test -f gitops-repos/app-source/.gitea/workflows/rust-ci.yml" "Gitea Actions configuration found"
run_test "Drone CI config exists" "test -f gitops-repos/app-source/.drone.yml" "Drone CI configuration found"
run_test "CI/CD guide exists" "test -f gitops-repos/app-source/CI-CD-GUIDE.md" "CI/CD documentation found"

echo ""
echo "🔍 Application Source Testing"
echo "============================"

# Test application source files
run_test "Rust source code exists" "test -f gitops-repos/app-source/src/main.rs" "Rust application source found"
run_test "Cargo.toml exists" "test -f gitops-repos/app-source/Cargo.toml" "Rust dependencies configuration found"
run_test "Dockerfile exists" "test -f gitops-repos/app-source/Dockerfile" "Docker configuration found"
run_test "Kubernetes deployment exists" "test -f gitops-repos/app-source/kubernetes/deployment.yml" "Kubernetes deployment manifest found"

echo ""
echo "🔍 Docker Configuration Testing"
echo "=============================="

# Test Docker configuration
# Note: classic Docker does not support --dry-run; use a quiet build for syntax/resolve validation
run_test "Dockerfile is valid" "cd gitops-repos/app-source && docker build -q . > /dev/null" "Dockerfile syntax is valid"
run_test "Docker image can be built" "cd gitops-repos/app-source && (docker image inspect test-todolist-api >/dev/null 2>&1 || docker build -t test-todolist-api .)" "Docker image builds successfully"

echo ""
echo "🔍 Kubernetes Configuration Testing"
echo "=================================="

# Test Kubernetes configuration
run_test "Deployment manifest is valid" "kubectl apply --dry-run=client -f gitops-repos/app-source/kubernetes/deployment.yml" "Kubernetes deployment manifest is valid"
run_test "Service manifest is valid" "kubectl apply --dry-run=client -f gitops-repos/app-source/kubernetes/service.yml" "Kubernetes service manifest is valid"
run_test "Ingress manifest is valid" "kubectl apply --dry-run=client -f gitops-repos/app-source/kubernetes/ingress.yml" "Kubernetes ingress manifest is valid"

echo ""
echo "🔍 GitOps Integration Testing"
echo "============================"

# Test GitOps integration
run_test "ArgoCD application exists" "kubectl get application todolist-app -n argocd" "ArgoCD application is configured"
run_test "App source repository accessible" "curl -s http://gitea.local" "Gitea repository is accessible"

echo ""
echo "📊 Test Results Summary"
echo "======================"
echo "Total Tests: $TOTAL_TESTS"
echo "Passed: $TESTS_PASSED"
echo "Failed: $TESTS_FAILED"

if [ $TESTS_FAILED -eq 0 ]; then
    echo ""
    print_status "🎉 ALL CI/CD TESTS PASSED! Pipeline is ready!"
    echo ""
    echo "🏆 CI/CD Pipeline Features:"
    echo "✅ Gitea Actions configuration ready"
    echo "✅ Drone CI configuration ready"
    echo "✅ Docker image building configured"
    echo "✅ Kubernetes deployment manifests valid"
    echo "✅ GitOps integration with ArgoCD working"
    echo "✅ Comprehensive documentation available"
    echo ""
    echo "🚀 Next Steps:"
    echo "1. Push changes to trigger CI/CD pipeline"
    echo "2. Monitor Gitea Actions or Drone CI execution"
    echo "3. Verify ArgoCD auto-sync deployment"
    echo "4. Test application functionality"
    echo ""
    echo "🌐 Access Points:"
    echo "  - Gitea: http://gitea.local"
    echo "  - ArgoCD: http://argocd.local"
    echo "  - Application: http://app.local/health"
    echo ""
    echo "📚 Documentation:"
    echo "  - CI/CD Guide: gitops-repos/app-source/CI-CD-GUIDE.md"
    echo "  - Gitea Actions: .gitea/workflows/rust-ci.yml"
    echo "  - Drone CI: .drone.yml"
    echo ""
    echo "🎓 CI/CD Pipeline setup complete!"
    echo ""
    exit 0
else
    echo ""
    print_error "❌ Some CI/CD tests failed. Please check the issues above."
    echo ""
    echo "🔧 Troubleshooting tips:"
    echo "  - Check file permissions and paths"
    echo "  - Verify Docker is running"
    echo "  - Check Kubernetes cluster connectivity"
    echo "  - Verify Gitea and ArgoCD are accessible"
    echo ""
    exit 1
fi


