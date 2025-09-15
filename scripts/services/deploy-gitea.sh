#!/usr/bin/env bash
set -euo pipefail

# Deploy Gitea Git Server with Persistent Storage
# Cloud-Native Gauntlet - Git Repository Server

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "Gitea Git Server Deployment"

# Configuration
GITEA_NAMESPACE="gitea"
REPO_ROOT=$(get_repo_root)

deploy_gitea() {
    log_step "Deploying Gitea"
    
    # Create namespace
    check_namespace "$GITEA_NAMESPACE"
    
    # Check if Gitea is already deployed
    if kubectl get deployment gitea -n "$GITEA_NAMESPACE" &>/dev/null; then
        log_info "Gitea already deployed"
        return 0
    fi
    
    # Apply Gitea manifests
    local gitea_manifests="$REPO_ROOT/kubernetes/gitea"
    if [[ -d "$gitea_manifests" ]]; then
        log_info "Applying Gitea manifests..."
        kubectl apply -f "$gitea_manifests/"
    else
        log_error "Gitea manifests directory not found: $gitea_manifests"
        return 1
    fi
    
    # Wait for deployment
    log_info "Waiting for Gitea to be ready..."
    wait_for_deployment "gitea" "$GITEA_NAMESPACE" 300
    
    log_success "Gitea deployed successfully"
}

setup_persistent_storage() {
    log_step "Configuring Persistent Storage"
    
    # Check if persistent storage migration is needed
    local migration_script="$REPO_ROOT/scripts/deploy/fix-gitea-persistent-storage.sh"
    if [[ -f "$migration_script" ]]; then
        log_info "Running persistent storage setup..."
        bash "$migration_script"
        log_success "Persistent storage configured"
    else
        log_info "Persistent storage migration script not found, assuming already configured"
    fi
}

verify_deployment() {
    log_step "Verifying Gitea Deployment"
    
    # Check deployment status
    local gitea_status=$(get_service_status "gitea" "$GITEA_NAMESPACE")
    log_info "Gitea Status: $gitea_status"
    
    # Check service and ingress
    if kubectl get service gitea -n "$GITEA_NAMESPACE" &>/dev/null; then
        log_success "Gitea service is available"
    fi
    
    if kubectl get ingress gitea-ingress -n "$GITEA_NAMESPACE" &>/dev/null; then
        log_success "Gitea ingress is configured"
        log_info "Gitea should be accessible at: http://gitea.local"
    fi
    
    # Check persistent volume
    if kubectl get pvc gitea-data -n "$GITEA_NAMESPACE" &>/dev/null; then
        local pvc_status=$(kubectl get pvc gitea-data -n "$GITEA_NAMESPACE" -o jsonpath='{.status.phase}')
        log_info "Persistent Volume Status: $pvc_status"
    fi
    
    # Show admin information
    log_info "Default admin credentials:"
    echo "  Username: gitea_admin"
    echo "  Password: gitea_admin"
    echo "  Change these after first login!"
}

main() {
    log_info "Starting Gitea deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    deploy_gitea
    setup_persistent_storage
    verify_deployment
    
    log_success "Gitea deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - Access Gitea at: http://gitea.local"
    echo "  - Login with admin credentials and change password"
    echo "  - Create repositories for your GitOps workflow"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
