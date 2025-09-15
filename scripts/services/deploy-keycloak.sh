#!/usr/bin/env bash
set -euo pipefail

# Deploy Keycloak Identity and Access Management
# Cloud-Native Gauntlet - Identity Provider

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "Keycloak Identity Provider Deployment"

# Configuration
KEYCLOAK_NAMESPACE="keycloak"
REPO_ROOT=$(get_repo_root)

deploy_keycloak() {
    log_step "Deploying Keycloak"
    
    # Create namespace
    check_namespace "$KEYCLOAK_NAMESPACE"
    
    # Check if Keycloak is already deployed
    if kubectl get deployment keycloak -n "$KEYCLOAK_NAMESPACE" &>/dev/null; then
        log_info "Keycloak already deployed"
        return 0
    fi
    
    # Apply Keycloak manifests
    local keycloak_manifests="$REPO_ROOT/kubernetes/keycloak"
    if [[ -d "$keycloak_manifests" ]]; then
        log_info "Applying Keycloak manifests..."
        kubectl apply -f "$keycloak_manifests/"
    else
        log_error "Keycloak manifests directory not found: $keycloak_manifests"
        return 1
    fi
    
    # Wait for deployment
    log_info "Waiting for Keycloak to be ready..."
    wait_for_deployment "keycloak" "$KEYCLOAK_NAMESPACE" 300
    
    log_success "Keycloak deployed successfully"
}

setup_keycloak_realm() {
    log_step "Setting up Keycloak Realm"
    
    # Check if setup script exists
    local setup_script="$REPO_ROOT/scripts/deploy/setup-keycloak-realm.sh"
    if [[ -f "$setup_script" ]]; then
        log_info "Running Keycloak realm setup..."
        bash "$setup_script"
        log_success "Keycloak realm configured"
    else
        log_warning "Keycloak realm setup script not found: $setup_script"
        log_info "Manual realm configuration may be required"
    fi
}

verify_deployment() {
    log_step "Verifying Keycloak Deployment"
    
    # Check deployment status
    local keycloak_status=$(get_service_status "keycloak" "$KEYCLOAK_NAMESPACE")
    log_info "Keycloak Status: $keycloak_status"
    
    # Check service and ingress
    if kubectl get service keycloak -n "$KEYCLOAK_NAMESPACE" &>/dev/null; then
        log_success "Keycloak service is available"
    fi
    
    if kubectl get ingress keycloak-ingress -n "$KEYCLOAK_NAMESPACE" &>/dev/null; then
        log_success "Keycloak ingress is configured"
        log_info "Keycloak should be accessible at: http://keycloak.local"
    fi
    
    # Show admin credentials location
    if kubectl get secret keycloak-admin -n "$KEYCLOAK_NAMESPACE" &>/dev/null; then
        log_info "Admin credentials available in secret 'keycloak-admin'"
        log_info "Access admin console at: http://keycloak.local/admin"
    fi
}

main() {
    log_info "Starting Keycloak deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    deploy_keycloak
    setup_keycloak_realm
    verify_deployment
    
    log_success "Keycloak deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - Access Keycloak at: http://keycloak.local"
    echo "  - Admin console: http://keycloak.local/admin"
    echo "  - Configure realm and clients as needed"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
