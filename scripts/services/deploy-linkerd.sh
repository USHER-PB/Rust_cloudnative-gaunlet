#!/usr/bin/env bash
set -euo pipefail

# Deploy Linkerd Service Mesh
# Cloud-Native Gauntlet Day 11 - Service Mesh

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "Linkerd Service Mesh Deployment"

# Configuration
LINKERD_NAMESPACE="linkerd"
LINKERD_VIZ_NAMESPACE="linkerd-viz"
REPO_ROOT=$(get_repo_root)

deploy_linkerd() {
    log_step "Deploying Linkerd Service Mesh"
    
    # Use existing Day 11 deployment script
    local day11_script="$REPO_ROOT/scripts/day11/deploy-day11.sh"
    if [[ -f "$day11_script" ]]; then
        log_info "Running Day 11 Linkerd deployment..."
        export PATH=$PATH:/home/usherking/.linkerd2/bin
        bash "$day11_script"
        log_success "Linkerd deployment completed"
    else
        log_error "Day 11 Linkerd deployment script not found: $day11_script"
        return 1
    fi
}

setup_dashboard_access() {
    log_step "Setting up Dashboard Access"
    
    # Kill any existing dashboard processes
    pkill -f "linkerd.*dashboard" || true
    
    # Start dashboard with port-forward
    log_info "Starting Linkerd dashboard on port 50750..."
    export PATH=$PATH:/home/usherking/.linkerd2/bin
    nohup linkerd viz dashboard --port 50750 > /dev/null 2>&1 &
    
    # Wait a moment for dashboard to start
    sleep 3
    
    # Verify dashboard is accessible
    if curl -s http://localhost:50750 > /dev/null; then
        log_success "Dashboard accessible at: http://localhost:50750"
    else
        log_warning "Dashboard may still be starting up"
    fi
}

verify_deployment() {
    log_step "Verifying Linkerd Deployment"
    
    export PATH=$PATH:/home/usherking/.linkerd2/bin
    
    # Check Linkerd installation
    if command -v linkerd &> /dev/null; then
        log_success "Linkerd CLI is available"
        
        # Run Linkerd checks
        if linkerd check --short &>/dev/null; then
            log_success "Linkerd control plane is healthy"
        else
            log_warning "Linkerd control plane has issues (check with: linkerd check)"
        fi
        
        # Check meshed services
        log_info "Checking meshed services..."
        linkerd viz stat deployments --all-namespaces 2>/dev/null || log_warning "Unable to get service mesh statistics"
        
    else
        log_error "Linkerd CLI not found"
        return 1
    fi
    
    # Check dashboard access
    if curl -s http://localhost:50750 > /dev/null; then
        log_success "Dashboard is accessible at: http://localhost:50750"
    else
        log_warning "Dashboard is not accessible"
    fi
}

main() {
    log_info "Starting Linkerd service mesh deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    deploy_linkerd
    setup_dashboard_access
    verify_deployment
    
    log_success "Linkerd service mesh deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - Access Linkerd dashboard at: http://localhost:50750"
    echo "  - Monitor service mesh traffic and mTLS"
    echo "  - All services are now secured with automatic mTLS"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
