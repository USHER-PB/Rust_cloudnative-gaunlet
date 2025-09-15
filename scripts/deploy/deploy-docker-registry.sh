#!/bin/bash

# ==============================================================================
# Deploy Local Docker Registry to K3s Cluster
# This script automatically deploys a Docker registry as a NodePort service
# for use with the Cloud-Native Gauntlet project.
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if kubectl is available and cluster is accessible
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed or not in PATH"
        exit 1
    fi
    
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        log_info "Make sure your K3s cluster is running and kubeconfig is properly configured"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Check if registry is already deployed
check_existing_registry() {
    log_info "Checking for existing Docker registry..."
    
    if kubectl get deployment docker-registry -n default &> /dev/null; then
        log_warning "Docker registry deployment already exists"
        
        # Check if it's running
        if kubectl get pods -l app=docker-registry -n default | grep -q "Running"; then
            log_success "Docker registry is already running"
            
            # Get the NodePort
            NODEPORT=$(kubectl get svc docker-registry -n default -o jsonpath='{.spec.ports[0].nodePort}')
            VM_IP=$(multipass info k3snode1 | grep "IPv4" | awk '{print $2}')
            
            log_success "Registry accessible at: http://${VM_IP}:${NODEPORT}"
            return 0
        else
            log_warning "Docker registry exists but not running, will redeploy"
            kubectl delete deployment docker-registry -n default || true
            kubectl delete service docker-registry -n default || true
        fi
    fi
    
    return 1
}

# Deploy the Docker registry
deploy_registry() {
    log_info "Deploying Docker registry to K3s cluster..."
    
    # Create the registry deployment and service
    kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: docker-registry
  namespace: default
  labels:
    app: docker-registry
spec:
  replicas: 1
  selector:
    matchLabels:
      app: docker-registry
  template:
    metadata:
      labels:
        app: docker-registry
    spec:
      containers:
      - name: registry
        image: registry:2
        ports:
        - containerPort: 5000
        env:
        - name: REGISTRY_STORAGE_FILESYSTEM_ROOTDIRECTORY
          value: /var/lib/registry
        - name: REGISTRY_HTTP_ADDR
          value: "0.0.0.0:5000"
        volumeMounts:
        - name: registry-storage
          mountPath: /var/lib/registry
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /v2/
            port: 5000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /v2/
            port: 5000
          initialDelaySeconds: 5
          periodSeconds: 5
      volumes:
      - name: registry-storage
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: docker-registry
  namespace: default
  labels:
    app: docker-registry
spec:
  selector:
    app: docker-registry
  ports:
  - port: 5000
    targetPort: 5000
    nodePort: 30500
    protocol: TCP
  type: NodePort
EOF

    log_success "Docker registry deployment created"
}

# Wait for registry to be ready
wait_for_registry() {
    log_info "Waiting for Docker registry to be ready..."
    
    # Wait for deployment to be ready
    if kubectl wait --for=condition=available deployment/docker-registry -n default --timeout=120s; then
        log_success "Docker registry deployment is ready"
    else
        log_error "Docker registry deployment failed to become ready"
        kubectl describe deployment docker-registry -n default
        exit 1
    fi
    
    # Wait for pod to be ready
    if kubectl wait --for=condition=ready pod -l app=docker-registry -n default --timeout=60s; then
        log_success "Docker registry pod is ready"
    else
        log_error "Docker registry pod failed to become ready"
        kubectl describe pods -l app=docker-registry -n default
        exit 1
    fi
}

# Test registry connectivity
test_registry() {
    log_info "Testing Docker registry connectivity..."
    
    # Get VM IP and NodePort
    VM_IP=$(multipass info k3snode1 | grep "IPv4" | awk '{print $2}')
    NODEPORT=$(kubectl get svc docker-registry -n default -o jsonpath='{.spec.ports[0].nodePort}')
    
    if [ -z "$VM_IP" ]; then
        log_error "Could not get k3snode1 IP address"
        exit 1
    fi
    
    REGISTRY_URL="http://${VM_IP}:${NODEPORT}"
    
    # Test registry API
    if curl -f "${REGISTRY_URL}/v2/" &> /dev/null; then
        log_success "Docker registry is accessible at: ${REGISTRY_URL}"
        log_success "Registry API responding correctly"
    else
        log_error "Docker registry is not accessible at: ${REGISTRY_URL}"
        log_info "Checking pod logs..."
        kubectl logs -l app=docker-registry -n default --tail=20
        exit 1
    fi
    
    # Update push script if needed
    update_push_script_port "$NODEPORT"
    
    return 0
}

# Update the push script to use the correct port
update_push_script_port() {
    local nodeport=$1
    local push_script="$PROJECT_ROOT/scripts/deploy/push_to_local_registry.sh"
    
    if [ -f "$push_script" ]; then
        log_info "Updating push script to use NodePort $nodeport..."
        
        # Update the registry port in the push script
        sed -i "s/REGISTRY_PORT=\"[0-9]*\"/REGISTRY_PORT=\"$nodeport\"/" "$push_script"
        
        log_success "Push script updated to use port $nodeport"
    else
        log_warning "Push script not found at: $push_script"
    fi
}

# Display registry information
show_registry_info() {
    VM_IP=$(multipass info k3snode1 | grep "IPv4" | awk '{print $2}')
    NODEPORT=$(kubectl get svc docker-registry -n default -o jsonpath='{.spec.ports[0].nodePort}')
    
    echo
    log_success "🎉 Docker Registry Deployment Complete!"
    echo
    echo "📋 Registry Information:"
    echo "   Registry URL: http://${VM_IP}:${NODEPORT}"
    echo "   Internal URL: docker-registry.default.svc.cluster.local:5000"
    echo "   NodePort: ${NODEPORT}"
    echo "   VM IP: ${VM_IP}"
    echo
    echo "🚀 Next Steps:"
    echo "   1. Push images: ./scripts/deploy/push_to_local_registry.sh"
    echo "   2. Deploy applications: ./scripts/deploy/setup-gitops-pipeline.sh"
    echo "   3. Access registry: curl http://${VM_IP}:${NODEPORT}/v2/"
    echo
}

# Main execution
main() {
    echo "🐳 Docker Registry Deployment Script"
    echo "===================================="
    echo
    
    check_prerequisites
    
    if check_existing_registry; then
        show_registry_info
        exit 0
    fi
    
    deploy_registry
    wait_for_registry
    test_registry
    show_registry_info
    
    log_success "Docker registry deployment completed successfully!"
}

# Run main function
main "$@"
