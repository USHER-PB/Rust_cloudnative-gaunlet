#!/usr/bin/env bash
set -euo pipefail

# Deploy TodoList Rust Application
# Cloud-Native Gauntlet - Main Application

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "TodoList Rust Application Deployment"

# Configuration
TODOLIST_NAMESPACE="todolist-api"
REPO_ROOT=$(get_repo_root)

build_and_push_image() {
    log_step "Building and Pushing Application Image"
    
    # Check if push script exists
    local push_script="$REPO_ROOT/scripts/deploy/push_to_local_registry.sh"
    if [[ -f "$push_script" ]]; then
        log_info "Building and pushing TodoList application image..."
        bash "$push_script"
        log_success "Application image built and pushed"
    else
        log_warning "Image push script not found: $push_script"
        log_info "Assuming image is already available"
    fi
}

deploy_todolist() {
    log_step "Deploying TodoList Application"
    
    # Create namespace
    check_namespace "$TODOLIST_NAMESPACE"
    
    # Check if application is already deployed
    if kubectl get deployment todolist-api -n "$TODOLIST_NAMESPACE" &>/dev/null; then
        log_info "TodoList application already deployed"
        return 0
    fi
    
    # Apply application manifests
    local app_manifest="$REPO_ROOT/todolist-app-standalone.yml"
    if [[ -f "$app_manifest" ]]; then
        log_info "Applying TodoList application manifest..."
        kubectl apply -f "$app_manifest"
    else
        log_error "TodoList application manifest not found: $app_manifest"
        return 1
    fi
    
    # Wait for deployment
    log_info "Waiting for TodoList application to be ready..."
    wait_for_deployment "todolist-api" "$TODOLIST_NAMESPACE" 300
    
    log_success "TodoList application deployed successfully"
}

run_database_migrations() {
    log_step "Running Database Migrations"
    
    # Check if migrations directory exists
    local migrations_dir="$REPO_ROOT/gitops-repos/app-source/migrations"
    if [[ -d "$migrations_dir" ]]; then
        log_info "Database migrations directory found"
        
        # Get a running pod to execute migrations
        local pod_name=$(kubectl get pods -n "$TODOLIST_NAMESPACE" -l app=todolist-api -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
        
        if [[ -n "$pod_name" ]]; then
            log_info "Running migrations in pod: $pod_name"
            # Note: Actual migration command would depend on your application setup
            # kubectl exec -n "$TODOLIST_NAMESPACE" "$pod_name" -- /app/migrate || log_warning "Migration command not available"
            log_info "Migrations would be executed here (implement based on your app)"
        else
            log_warning "No running TodoList pods found for migration"
        fi
    else
        log_info "No migrations directory found, skipping database migrations"
    fi
}

verify_deployment() {
    log_step "Verifying TodoList Deployment"
    
    # Check deployment status
    local app_status=$(get_service_status "todolist-api" "$TODOLIST_NAMESPACE")
    log_info "TodoList Application: $app_status"
    
    # Check service
    if kubectl get service todolist-api -n "$TODOLIST_NAMESPACE" &>/dev/null; then
        log_success "TodoList service is available"
    fi
    
    # Check ingress
    if kubectl get ingress todolist-api-ingress -n "$TODOLIST_NAMESPACE" &>/dev/null; then
        log_success "TodoList ingress is configured"
        log_info "TodoList API should be accessible at: http://todolist.local"
    fi
    
    # Test API endpoint
    local api_url="http://todolist.local/health"
    if curl -s "$api_url" &>/dev/null; then
        log_success "TodoList API is responding"
    else
        log_warning "TodoList API health check failed (may still be starting)"
    fi
    
    # Check database connection
    if kubectl get secret postgres-app -n "$TODOLIST_NAMESPACE" &>/dev/null; then
        log_success "Database connection secret is available"
    else
        log_warning "Database connection secret not found"
    fi
}

main() {
    log_info "Starting TodoList application deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    build_and_push_image
    deploy_todolist
    run_database_migrations
    verify_deployment
    
    log_success "TodoList application deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - Access TodoList API at: http://todolist.local"
    echo "  - Test API endpoints: http://todolist.local/health"
    echo "  - Monitor application logs and metrics"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
