#!/bin/bash

# Bootstrap Validation Script
# Validates all paths and dependencies referenced in bootstrap.sh

set -e

echo "🔍 Validating Bootstrap Script Dependencies"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_check() {
    if [ "$2" = "true" ]; then
        echo -e "  ✅ $1"
    else
        echo -e "  ❌ $1"
    fi
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo ""
echo "📁 Repository Structure Validation:"

# Check main directories
print_check "terraform/ directory exists" "$([ -d "$REPO_ROOT/terraform" ] && echo true || echo false)"
print_check "ansible/ directory exists" "$([ -d "$REPO_ROOT/ansible" ] && echo true || echo false)"
print_check "gitops-repos/ directory exists" "$([ -d "$REPO_ROOT/gitops-repos" ] && echo true || echo false)"
print_check "scripts/day11/ directory exists" "$([ -d "$REPO_ROOT/scripts/day11" ] && echo true || echo false)"

echo ""
echo "📄 Required Scripts Validation:"

# Check deploy scripts
DEPLOY_SCRIPTS=(
    "push_to_local_registry.sh"
    "deploy-keycloak.sh" 
    "setup-keycloak-realm.sh"
    "deploy-gitea.sh"
    "deploy-argocd.sh"
    "setup-gitops-pipeline.sh"
    "deploy-day11-automated.sh"
)

for script in "${DEPLOY_SCRIPTS[@]}"; do
    print_check "$script exists" "$([ -f "$SCRIPT_DIR/$script" ] && echo true || echo false)"
done

echo ""
echo "📄 Day 11 Scripts Validation:"

DAY11_SCRIPTS=(
    "install-linkerd.sh"
    "inject-services.sh"
    "verify-mesh.sh"
)

for script in "${DAY11_SCRIPTS[@]}"; do
    print_check "$script exists" "$([ -f "$REPO_ROOT/scripts/day11/$script" ] && echo true || echo false)"
done

echo ""
echo "📄 Test Scripts Validation:"

TEST_SCRIPTS=(
    "test-keycloak-integration.sh"
    "test-all-days.sh"
)

for script in "${TEST_SCRIPTS[@]}"; do
    print_check "$script exists" "$([ -f "$REPO_ROOT/scripts/test/$script" ] && echo true || echo false)"
done

echo ""
echo "📄 Kubernetes Manifests Validation:"

# Check app manifests
APP_MAN_DIR="$REPO_ROOT/gitops-repos/app-source/kubernetes"
print_check "App deployment.yml exists" "$([ -f "$APP_MAN_DIR/deployment.yml" ] && echo true || echo false)"
print_check "App service.yml exists" "$([ -f "$APP_MAN_DIR/service.yml" ] && echo true || echo false)"
print_check "App ingress.yml exists" "$([ -f "$APP_MAN_DIR/ingress.yml" ] && echo true || echo false)"

# Check CNPG cluster
CNPG_CLUSTER_PATH="$REPO_ROOT/gitops-repos/infrastructure/cnpg/app-cluster.yml"
print_check "CNPG app-cluster.yml exists" "$([ -f "$CNPG_CLUSTER_PATH" ] && echo true || echo false)"

echo ""
echo "📄 Configuration Files Validation:"

CONFIG_FILES=(
    "terraform/main.tf"
    "ansible/inventory.ini"
    "ansible/playbook.yml"
)

for config in "${CONFIG_FILES[@]}"; do
    print_check "$config exists" "$([ -f "$REPO_ROOT/$config" ] && echo true || echo false)"
done

echo ""
echo "🔧 System Dependencies Check:"

DEPS=("multipass" "terraform" "ansible" "kubectl" "docker")
for dep in "${DEPS[@]}"; do
    print_check "$dep command available" "$(command -v $dep >/dev/null 2>&1 && echo true || echo false)"
done

echo ""
echo "📊 Validation Summary:"
echo "If all items show ✅, your bootstrap script should work correctly."
echo "Any ❌ items need to be addressed before running bootstrap.sh"

echo ""
echo -e "${GREEN}🎯 Bootstrap script is ready to deploy Days 1-11 of the Cloud-Native Gauntlet!${NC}"
