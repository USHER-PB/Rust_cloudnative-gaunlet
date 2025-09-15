#!/usr/bin/env bash
set -euo pipefail

# Deploy ArgoCD GitOps Continuous Delivery
# Cloud-Native Gauntlet - GitOps Platform

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "ArgoCD GitOps Platform Deployment"

# Configuration
ARGOCD_NAMESPACE="argocd"
REPO_ROOT=$(get_repo_root)

deploy_argocd() {
    log_step "Deploying ArgoCD"
    
    # Create namespace
    check_namespace "$ARGOCD_NAMESPACE"
    
    # Check if ArgoCD is already deployed
    if kubectl get deployment argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        log_info "ArgoCD already deployed"
        return 0
    fi
    
    # Apply ArgoCD manifests
    local argocd_manifests="$REPO_ROOT/kubernetes/argocd"
    if [[ -d "$argocd_manifests" ]]; then
        log_info "Applying ArgoCD manifests..."
        kubectl apply -f "$argocd_manifests/"
    else
        log_error "ArgoCD manifests directory not found: $argocd_manifests"
        return 1
    fi
    
    # Wait for deployments
    log_info "Waiting for ArgoCD components to be ready..."
    wait_for_deployment "argocd-server" "$ARGOCD_NAMESPACE" 300
    wait_for_deployment "argocd-repo-server" "$ARGOCD_NAMESPACE" 300
    wait_for_deployment "argocd-application-controller" "$ARGOCD_NAMESPACE" 300
    
    log_success "ArgoCD deployed successfully"
}

setup_gitops_pipeline() {
    log_step "Setting up GitOps Pipeline"
    
    # Check if GitOps setup script exists
    local gitops_script="$REPO_ROOT/scripts/deploy/setup-gitops-pipeline.sh"
    if [[ -f "$gitops_script" ]]; then
        log_info "Running GitOps pipeline setup..."
        bash "$gitops_script"
        log_success "GitOps pipeline configured"
    else
        log_warning "GitOps pipeline setup script not found: $gitops_script"
        log_info "Manual GitOps configuration may be required"
    fi
}

verify_deployment() {
    log_step "Verifying ArgoCD Deployment"
    
    # Check deployment statuses
    local server_status=$(get_service_status "argocd-server" "$ARGOCD_NAMESPACE")
    local repo_status=$(get_service_status "argocd-repo-server" "$ARGOCD_NAMESPACE")
    local controller_status=$(get_service_status "argocd-application-controller" "$ARGOCD_NAMESPACE")
    
    log_info "ArgoCD Server: $server_status"
    log_info "ArgoCD Repo Server: $repo_status"
    log_info "ArgoCD Application Controller: $controller_status"
    
    # Check service and ingress
    if kubectl get service argocd-server -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        log_success "ArgoCD server service is available"
    fi
    
    if kubectl get ingress argocd-server-ingress -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        log_success "ArgoCD ingress is configured"
        log_info "ArgoCD should be accessible at: http://argocd.local"
    fi
    
    # Show admin password location
    if kubectl get secret argocd-initial-admin-secret -n "$ARGOCD_NAMESPACE" &>/dev/null; then
        log_info "Admin password available in secret 'argocd-initial-admin-secret'"
        local admin_password=$(kubectl get secret argocd-initial-admin-secret -n "$ARGOCD_NAMESPACE" -o jsonpath='{.data.password}' | base64 -d 2>/dev/null || echo "Unable to decode")
        if [[ "$admin_password" != "Unable to decode" ]]; then
            log_info "Admin credentials:"
            echo "  Username: admin"
            echo "  Password: $admin_password"
        fi
    fi
}

main() {
    log_info "Starting ArgoCD deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    deploy_argocd
    setup_gitops_pipeline
    verify_deployment
    
    log_success "ArgoCD deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - Access ArgoCD at: http://argocd.local"
    echo "  - Login with admin credentials"
    echo "  - Configure GitOps applications and repositories"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
