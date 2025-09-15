#!/usr/bin/env bash
set -euo pipefail

# Deploy CloudNativePG (CNPG) PostgreSQL Operator
# Cloud-Native Gauntlet - Database Infrastructure

# Load common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../common/utils.sh"

print_header "CloudNativePG (CNPG) Deployment"

# Configuration
CNPG_NAMESPACE="cnpg-system"
CNPG_VERSION="1.20.0"
POSTGRES_NAMESPACE="todolist-api"

deploy_cnpg() {
    log_step "Installing CloudNativePG Operator"
    
    # Check if CNPG is already installed
    if kubectl get deployment cnpg-controller-manager -n "$CNPG_NAMESPACE" &>/dev/null; then
        log_info "CNPG operator already installed"
        return 0
    fi
    
    # Create namespace
    check_namespace "$CNPG_NAMESPACE"
    
    # Install CNPG operator
    log_info "Installing CNPG operator version $CNPG_VERSION..."
    kubectl apply -f "https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-${CNPG_VERSION}/releases/cnpg-${CNPG_VERSION}.yaml"
    
    # Wait for operator to be ready
    log_info "Waiting for CNPG operator to be ready..."
    wait_for_deployment "cnpg-controller-manager" "$CNPG_NAMESPACE" 300
    
    log_success "CNPG operator installed successfully"
}

deploy_postgres_cluster() {
    log_step "Deploying PostgreSQL Cluster"
    
    # Create application namespace
    check_namespace "$POSTGRES_NAMESPACE"
    
    # Check if PostgreSQL cluster already exists
    if kubectl get cluster postgres -n "$POSTGRES_NAMESPACE" &>/dev/null; then
        log_info "PostgreSQL cluster already exists"
        return 0
    fi
    
    # Create PostgreSQL cluster manifest
    local postgres_manifest="/tmp/postgres-cluster.yaml"
    cat > "$postgres_manifest" << 'EOF'
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: postgres
  namespace: todolist-api
spec:
  instances: 1
  
  postgresql:
    parameters:
      max_connections: "200"
      shared_buffers: "256MB"
      effective_cache_size: "1GB"
      
  bootstrap:
    initdb:
      database: todolist
      owner: todolist_user
      secret:
        name: postgres-credentials
        
  storage:
    size: 1Gi
    storageClass: local-path
    
  monitoring:
    enabled: false
---
apiVersion: v1
kind: Secret
metadata:
  name: postgres-credentials
  namespace: todolist-api
type: kubernetes.io/basic-auth
data:
  username: dG9kb2xpc3RfdXNlcg== # todolist_user
  password: dG9kb2xpc3RfcGFzcw== # todolist_pass
EOF
    
    log_info "Creating PostgreSQL cluster..."
    kubectl apply -f "$postgres_manifest"
    
    # Wait for cluster to be ready
    log_info "Waiting for PostgreSQL cluster to be ready..."
    kubectl wait --for=condition=Ready cluster/postgres -n "$POSTGRES_NAMESPACE" --timeout=300s
    
    # Clean up temporary file
    rm -f "$postgres_manifest"
    
    log_success "PostgreSQL cluster deployed successfully"
}

verify_deployment() {
    log_step "Verifying CNPG Deployment"
    
    # Check operator status
    local operator_status=$(get_service_status "cnpg-controller-manager" "$CNPG_NAMESPACE")
    log_info "CNPG Operator: $operator_status"
    
    # Check PostgreSQL cluster status
    if kubectl get cluster postgres -n "$POSTGRES_NAMESPACE" &>/dev/null; then
        local cluster_status=$(kubectl get cluster postgres -n "$POSTGRES_NAMESPACE" -o jsonpath='{.status.phase}' 2>/dev/null || echo "Unknown")
        log_info "PostgreSQL Cluster: $cluster_status"
        
        if [[ "$cluster_status" == "Cluster in healthy state" ]]; then
            log_success "PostgreSQL cluster is healthy"
        else
            log_warning "PostgreSQL cluster status: $cluster_status"
        fi
    else
        log_warning "PostgreSQL cluster not found"
    fi
    
    # Show connection information
    if kubectl get secret postgres-app -n "$POSTGRES_NAMESPACE" &>/dev/null; then
        log_info "Database connection secret 'postgres-app' is available"
        log_info "Connection details:"
        echo "  Host: postgres-rw.todolist-api.svc.cluster.local"
        echo "  Port: 5432"
        echo "  Database: todolist"
        echo "  Username: Available in secret 'postgres-app'"
        echo "  Password: Available in secret 'postgres-app'"
    fi
}

main() {
    log_info "Starting CNPG deployment..."
    
    # Verify prerequisites
    check_kubectl
    
    # Deploy components
    deploy_cnpg
    deploy_postgres_cluster
    verify_deployment
    
    log_success "CNPG deployment completed successfully!"
    echo ""
    log_info "Next steps:"
    echo "  - PostgreSQL is ready for application connections"
    echo "  - Use secret 'postgres-app' for database credentials"
    echo "  - Connection host: postgres-rw.todolist-api.svc.cluster.local:5432"
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
