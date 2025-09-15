#!/usr/bin/env bash

# Common utilities for Cloud-Native Gauntlet deployment scripts
# Shared functions, colors, and configurations

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ️  [INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}✅ [SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠️  [WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}❌ [ERROR]${NC} $1"
}

log_step() {
    echo -e "${PURPLE}🔄 [STEP]${NC} $1"
}

# Progress indicators
print_separator() {
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

print_header() {
    echo ""
    print_separator
    echo -e "${CYAN}🚀 $1${NC}"
    print_separator
    echo ""
}

# Wait functions
wait_for_pods() {
    local namespace=$1
    local timeout=${2:-300}
    
    log_info "Waiting for pods in namespace '$namespace' to be ready..."
    kubectl wait --for=condition=ready pod --all -n "$namespace" --timeout="${timeout}s" || {
        log_warning "Some pods may still be starting in namespace '$namespace'"
        kubectl get pods -n "$namespace"
    }
}

wait_for_deployment() {
    local deployment=$1
    local namespace=$2
    local timeout=${3:-300}
    
    log_info "Waiting for deployment '$deployment' in namespace '$namespace'..."
    kubectl rollout status deployment/"$deployment" -n "$namespace" --timeout="${timeout}s"
}

# Validation functions
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed or not in PATH"
        return 1
    fi
    
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        return 1
    fi
    
    log_success "Kubernetes cluster connection verified"
}

check_namespace() {
    local namespace=$1
    if ! kubectl get namespace "$namespace" &> /dev/null; then
        log_info "Creating namespace '$namespace'..."
        kubectl create namespace "$namespace"
        log_success "Namespace '$namespace' created"
    else
        log_info "Namespace '$namespace' already exists"
    fi
}

# Service status functions
get_service_status() {
    local service_name=$1
    local namespace=$2
    
    local ready_pods=$(kubectl get pods -n "$namespace" -l app="$service_name" --field-selector=status.phase=Running -o jsonpath='{.items[*].metadata.name}' 2>/dev/null | wc -w)
    local total_pods=$(kubectl get pods -n "$namespace" -l app="$service_name" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null | wc -w)
    
    if [[ $ready_pods -gt 0 && $ready_pods -eq $total_pods ]]; then
        echo "✅ Running ($ready_pods/$total_pods)"
    elif [[ $total_pods -gt 0 ]]; then
        echo "⏳ Starting ($ready_pods/$total_pods)"
    else
        echo "❌ Not deployed"
    fi
}

# Confirmation functions
confirm_action() {
    local message=$1
    local default=${2:-"y"}
    
    if [[ "$default" == "y" ]]; then
        read -p "$(echo -e "${YELLOW}❓ $message [Y/n]:${NC} ")" -n 1 -r
    else
        read -p "$(echo -e "${YELLOW}❓ $message [y/N]:${NC} ")" -n 1 -r
    fi
    
    echo ""
    
    if [[ "$default" == "y" ]]; then
        [[ $REPLY =~ ^[Nn]$ ]] && return 1 || return 0
    else
        [[ $REPLY =~ ^[Yy]$ ]] && return 0 || return 1
    fi
}

# Path helpers
get_script_dir() {
    echo "$(cd "$(dirname "${BASH_SOURCE[1]}")" && pwd)"
}

get_repo_root() {
    local script_dir=$(get_script_dir)
    echo "$(cd "$script_dir/../.." && pwd)"
}

# Export functions for use in other scripts
export -f log_info log_success log_warning log_error log_step
export -f print_separator print_header
export -f wait_for_pods wait_for_deployment
export -f check_kubectl check_namespace
export -f get_service_status confirm_action
export -f get_script_dir get_repo_root
