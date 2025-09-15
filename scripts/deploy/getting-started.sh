#!/bin/bash
set -euo pipefail

echo "🚀 Welcome to the Cloud-Native Gauntlet!"
echo "========================================"
echo ""
echo "This script will help you get started with the project."
echo ""

# Check if user wants to proceed
read -p "Do you want to run the complete setup? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "No problem! Here's what you can do:"
    echo ""
    echo "📚 Read the documentation:"
    echo "   - docs/user-guide.md (START HERE!)"
    echo "   - docs/complete-setup-guide.md"
    echo "   - docs/architecture-diagram.md"
    echo ""
    echo "🛠️  Manual setup:"
    echo "   - ./bootstrap.sh (complete setup)"
    echo "   - ./deploy-keycloak.sh (just Keycloak)"
    echo "   - ./deploy-gitea.sh (just Gitea)"
    echo ""
    echo "🧪 Test the system:"
    echo "   - ./test-keycloak-integration.sh"
    echo "   - curl http://todolist-api.local/api/health"
    echo ""
    exit 0
fi

echo "🔍 Checking prerequisites..."

# Check required tools
MISSING_TOOLS=()

command -v multipass >/dev/null 2>&1 || MISSING_TOOLS+=("multipass")
command -v terraform >/dev/null 2>&1 || MISSING_TOOLS+=("terraform")
command -v ansible >/dev/null 2>&1 || MISSING_TOOLS+=("ansible")
command -v docker >/dev/null 2>&1 || MISSING_TOOLS+=("docker")
command -v kubectl >/dev/null 2>&1 || MISSING_TOOLS+=("kubectl")
command -v rustc >/dev/null 2>&1 || MISSING_TOOLS+=("rust")
command -v jq >/dev/null 2>&1 || MISSING_TOOLS+=("jq")

if [ ${#MISSING_TOOLS[@]} -ne 0 ]; then
    echo "❌ Missing required tools: ${MISSING_TOOLS[*]}"
    echo ""
    echo "Please install the missing tools first:"
    echo ""
    for tool in "${MISSING_TOOLS[@]}"; do
        case $tool in
            "multipass")
                echo "  - Multipass: sudo snap install multipass"
                ;;
            "terraform")
                echo "  - Terraform: https://terraform.io/downloads"
                ;;
            "ansible")
                echo "  - Ansible: sudo apt install ansible"
                ;;
            "docker")
                echo "  - Docker: sudo apt install docker.io"
                ;;
            "kubectl")
                echo "  - kubectl: https://kubernetes.io/docs/tasks/tools/"
                ;;
            "rust")
                echo "  - Rust: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
                ;;
            "jq")
                echo "  - jq: sudo apt install jq"
                ;;
        esac
    done
    echo ""
    echo "After installing the tools, run this script again."
    exit 1
fi

echo "✅ All prerequisites are installed!"
echo ""

# Check system resources
echo "🔍 Checking system resources..."

# Check available memory
AVAILABLE_MEM=$(free -g | awk '/^Mem:/{print $7}')
if [ "$AVAILABLE_MEM" -lt 4 ]; then
    echo "⚠️  Warning: You have less than 4GB available memory. The system may run slowly."
    echo "   Available: ${AVAILABLE_MEM}GB"
    echo ""
fi

# Check available disk space
AVAILABLE_DISK=$(df -BG . | awk 'NR==2{print $4}' | sed 's/G//')
if [ "$AVAILABLE_DISK" -lt 20 ]; then
    echo "⚠️  Warning: You have less than 20GB available disk space. The system may run out of space."
    echo "   Available: ${AVAILABLE_DISK}GB"
    echo ""
fi

echo "🚀 Starting the Cloud-Native Gauntlet setup..."
echo ""
echo "This will take approximately 30-45 minutes."
echo "The setup includes:"
echo "  - Creating 2 VMs with Multipass"
echo "  - Installing K3s Kubernetes cluster"
echo "  - Deploying PostgreSQL database"
echo "  - Setting up Keycloak authentication"
echo "  - Deploying the Rust application"
echo "  - Configuring GitOps with Gitea and ArgoCD"
echo "  - Preparing for Day 11 service mesh implementation"
echo ""

read -p "Continue with setup? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Setup cancelled. You can run ./bootstrap.sh when you're ready."
    exit 0
fi

echo "🏗️  Starting infrastructure setup..."
echo ""

# Run the bootstrap script
if [ -f "./bootstrap.sh" ]; then
    chmod +x ./bootstrap.sh
    ./bootstrap.sh
else
    echo "❌ bootstrap.sh not found. Please make sure you're in the project root directory."
    exit 1
fi

echo ""
echo "🎉 Setup completed successfully!"
echo ""
echo "📋 What's been deployed:"
echo "  - K3s cluster with 2 nodes"
echo "  - PostgreSQL database cluster"
echo "  - Keycloak authentication server"
echo "  - Rust TodoList API"
echo "  - Gitea Git server"
echo "  - ArgoCD GitOps controller"
echo "  - Service mesh (Day 11 - to be implemented)"
echo ""
echo "🌐 Access your services:"
echo "  - API: http://todolist-api.local/api/health"
echo "  - Keycloak: http://keycloak.local/admin"
echo "  - Gitea: http://gitea.local"
echo "  - ArgoCD: http://argocd.local"
echo ""
echo "🧪 Test the system:"
echo "  - ./test-keycloak-integration.sh"
echo "  - kubectl get pods --all-namespaces"
echo ""
echo "📚 Read the documentation:"
echo "  - docs/user-guide.md (how to use the system)"
echo "  - docs/architecture-diagram.md (system overview)"
echo "  - docs/complete-setup-guide.md (detailed setup)"
echo ""
echo "🎓 Congratulations! You've completed the Cloud-Native Gauntlet!"
echo ""
echo "May your YAMLs align, may your pods stay Running, and may you forever remember: kubectl describe 🙏"

