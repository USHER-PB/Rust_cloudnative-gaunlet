#!/usr/bin/env bash
set -euo pipefail

# Master Cloud-Native Gauntlet Deployment Script
# Orchestrates deployment of all services in the correct order

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common/utils.sh"

print_header "Cloud-Native Gauntlet - Complete Stack Deployment"

# Configuration
SERVICES_DIR="$SCRIPT_DIR/services"
DEPLOY_TIMEOUT=600

# Service deployment order (dependencies matter!)
SERVICES=(
    "cnpg"          # Database infrastructure first
    "keycloak"      # Identity provider
    "gitea"         # Git server
    "argocd"        # GitOps platform
    "todolist"      # Main application
    "linkerd"       # Service mesh (last, to mesh existing services)
)

# Service descriptions
declare -A SERVICE_DESCRIPTIONS=(
    ["cnpg"]="CloudNativePG PostgreSQL Database"
    ["keycloak"]="Keycloak Identity Provider"
    ["gitea"]="Gitea Git Server"
    ["argocd"]="ArgoCD GitOps Platform"
    ["todolist"]="TodoList Rust Application"
    ["linkerd"]="Linkerd Service Mesh"
)

show_deployment_plan() {
    print_header "Deployment Plan"
    
    log_info "The following services will be deployed in order:"
    echo ""
    
    for i in "${!SERVICES[@]}"; do
        local service="${SERVICES[$i]}"
        local description="${SERVICE_DESCRIPTIONS[$service]}"
        echo "  $((i+1)). $description"
    done
    
    echo ""
    log_info "Total estimated time: 10-15 minutes"
    echo ""
}

check_prerequisites() {
    log_step "Checking Prerequisites"
    
    # Check kubectl
    check_kubectl
    
    # Check if all service scripts exist
    local missing_scripts=()
    for service in "${SERVICES[@]}"; do
        local script="$SERVICES_DIR/deploy-$service.sh"
        if [[ ! -f "$script" ]]; then
            missing_scripts+=("$script")
        fi
    done
    
    if [[ ${#missing_scripts[@]} -gt 0 ]]; then
        log_error "Missing service deployment scripts:"
        for script in "${missing_scripts[@]}"; do
            echo "  - $script"
        done
        return 1
    fi
    
    log_success "All prerequisites met"
}

deploy_service() {
    local service=$1
    local script="$SERVICES_DIR/deploy-$service.sh"
    local description="${SERVICE_DESCRIPTIONS[$service]}"
    
    print_header "Deploying: $description"
    
    log_info "Starting deployment of $service..."
    
    # Make script executable
    chmod +x "$script"
    
    # Run deployment script
    if bash "$script"; then
        log_success "$description deployed successfully"
        return 0
    else
        log_error "$description deployment failed"
        return 1
    fi
}

show_deployment_status() {
    print_header "Deployment Status Summary"
    
    # Check each service status
    log_info "Service Status Overview:"
    echo ""
    
    # CNPG
    local cnpg_status=$(get_service_status "cnpg-controller-manager" "cnpg-system" 2>/dev/null || echo "❌ Not deployed")
    echo "  📊 Database (CNPG): $cnpg_status"
    
    # Keycloak
    local keycloak_status=$(get_service_status "keycloak" "keycloak" 2>/dev/null || echo "❌ Not deployed")
    echo "  🔐 Identity (Keycloak): $keycloak_status"
    
    # Gitea
    local gitea_status=$(get_service_status "gitea" "gitea" 2>/dev/null || echo "❌ Not deployed")
    echo "  📚 Git Server (Gitea): $gitea_status"
    
    # ArgoCD
    local argocd_status=$(get_service_status "argocd-server" "argocd" 2>/dev/null || echo "❌ Not deployed")
    echo "  🔄 GitOps (ArgoCD): $argocd_status"
    
    # TodoList
    local todolist_status=$(get_service_status "todolist-api" "todolist-api" 2>/dev/null || echo "❌ Not deployed")
    echo "  📝 Application (TodoList): $todolist_status"
    
    # Linkerd
    local linkerd_status="❌ Not deployed"
    if command -v linkerd &> /dev/null && linkerd check --short &>/dev/null; then
        linkerd_status="✅ Running (Service Mesh Active)"
    fi
    echo "  🕸️  Service Mesh (Linkerd): $linkerd_status"
    
    echo ""
}

show_access_information() {
    print_header "Service Access Information"
    
    log_info "Your Cloud-Native stack is accessible at:"
    echo ""
    echo "  🔐 Keycloak (Identity):     http://keycloak.local"
    echo "  📚 Gitea (Git Server):     http://gitea.local"
    echo "  🔄 ArgoCD (GitOps):        http://argocd.local"
    echo "  📝 TodoList API:           http://todolist.local"
    echo "  🕸️  Linkerd Dashboard:     http://localhost:50750"
    echo ""
    
    log_info "Default credentials (change after first login):"
    echo "  Gitea:   gitea_admin / gitea_admin"
    echo "  ArgoCD:  admin / (check secret argocd-initial-admin-secret)"
    echo ""
}

show_useful_commands() {
    print_header "Useful Commands"
    
    log_info "Monitor your deployment:"
    echo ""
    echo "  # Check all pods across namespaces"
    echo "  kubectl get pods -A"
    echo ""
    echo "  # Check service mesh status"
    echo "  export PATH=\$PATH:/home/usherking/.linkerd2/bin"
    echo "  linkerd check"
    echo "  linkerd viz stat deployments --all-namespaces"
    echo ""
    echo "  # View service logs"
    echo "  kubectl logs -f deployment/todolist-api -n todolist-api"
    echo "  kubectl logs -f deployment/keycloak -n keycloak"
    echo ""
    echo "  # Restart a service"
    echo "  kubectl rollout restart deployment/todolist-api -n todolist-api"
    echo ""
}

main() {
    local start_time=$(date +%s)
    
    log_info "Starting Cloud-Native Gauntlet complete deployment..."
    echo ""
    
    # Show what will be deployed
    show_deployment_plan
    
    # Ask for confirmation
    if ! confirm_action "Proceed with complete stack deployment?"; then
        log_info "Deployment cancelled by user"
        exit 0
    fi
    
    # Check prerequisites
    check_prerequisites
    
    # Deploy services in order
    local failed_services=()
    for service in "${SERVICES[@]}"; do
        if ! deploy_service "$service"; then
            failed_services+=("$service")
            log_warning "Continuing with remaining services..."
        fi
        
        # Brief pause between services
        sleep 2
    done
    
    # Calculate deployment time
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local minutes=$((duration / 60))
    local seconds=$((duration % 60))
    
    print_header "Deployment Complete!"
    
    if [[ ${#failed_services[@]} -eq 0 ]]; then
        log_success "🎉 All services deployed successfully!"
        log_info "Total deployment time: ${minutes}m ${seconds}s"
    else
        log_warning "⚠️  Deployment completed with some failures:"
        for service in "${failed_services[@]}"; do
            echo "  - ${SERVICE_DESCRIPTIONS[$service]}"
        done
        log_info "Check individual service logs for troubleshooting"
    fi
    
    echo ""
    show_deployment_status
    show_access_information
    show_useful_commands
    
    log_success "🏆 Cloud-Native Gauntlet deployment finished!"
    log_info "Your complete cloud-native stack is ready for use!"
}

# Handle script interruption
trap 'log_error "Deployment interrupted by user"; exit 130' INT

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
