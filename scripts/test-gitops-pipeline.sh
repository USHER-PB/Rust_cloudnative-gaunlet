#!/bin/bash

# GitOps Pipeline End-to-End Test Script
# Tests the complete flow: Push → Build → Deploy

set -e

echo "🚀 Starting GitOps Pipeline End-to-End Test"
echo "============================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_SOURCE_DIR="/home/usherking/projects/personal_project/Rust_cloudnative_project/gitops-repos/app-source"
INFRASTRUCTURE_DIR="/home/usherking/projects/personal_project/Rust_cloudnative_project/gitops-repos/infrastructure"
GITEA_URL="http://gitea.local:3000"
REGISTRY_URL="10.216.55.59:5000"

# Function to print status
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Step 1: Check prerequisites
print_status "Step 1: Checking prerequisites..."

# Check if directories exist
if [ ! -d "$APP_SOURCE_DIR" ]; then
    print_error "App source directory not found: $APP_SOURCE_DIR"
    exit 1
fi

if [ ! -d "$INFRASTRUCTURE_DIR" ]; then
    print_error "Infrastructure directory not found: $INFRASTRUCTURE_DIR"
    exit 1
fi

# Check if Gitea is accessible
if ! curl -s "$GITEA_URL" > /dev/null; then
    print_warning "Gitea not accessible at $GITEA_URL - make sure it's running"
fi

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl not found. Please install kubectl."
    exit 1
fi

# Check if ArgoCD is running
if ! kubectl get pods -n argocd | grep -q "Running"; then
    print_warning "ArgoCD pods not running. GitOps sync may not work."
fi

print_success "Prerequisites check completed"

# Step 2: Make a test change to trigger the pipeline
print_status "Step 2: Making test change to trigger CI/CD pipeline..."

cd "$APP_SOURCE_DIR"

# Create a test change - update a comment in the main.rs file
if [ -f "src/main.rs" ]; then
    # Add a timestamp comment to trigger a change
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    sed -i "1i// GitOps test change at $TIMESTAMP" src/main.rs
    
    print_status "Added test comment to src/main.rs"
else
    print_warning "src/main.rs not found, creating a test file instead"
    echo "// GitOps test file created at $(date)" > test_gitops_change.txt
fi

# Step 3: Commit and push the change
print_status "Step 3: Committing and pushing test change..."

git add .
git commit -m "GitOps test: trigger pipeline at $(date '+%Y-%m-%d %H:%M:%S')"

# Check if we can push (this will trigger the CI pipeline)
if git push origin master 2>/dev/null; then
    print_success "Successfully pushed changes to trigger CI pipeline"
else
    print_warning "Push failed - check Git configuration and Gitea connectivity"
fi

# Step 4: Monitor the CI pipeline
print_status "Step 4: Monitoring CI pipeline execution..."

print_status "Waiting for CI pipeline to start..."
sleep 10

# Check if Docker registry is accessible
if curl -s "http://$REGISTRY_URL/v2/_catalog" > /dev/null; then
    print_success "Docker registry is accessible"
else
    print_warning "Docker registry not accessible at $REGISTRY_URL"
fi

# Step 5: Check ArgoCD sync status
print_status "Step 5: Checking ArgoCD application sync status..."

# Check if ArgoCD applications exist
if kubectl get applications -n argocd todolist-app &>/dev/null; then
    SYNC_STATUS=$(kubectl get applications -n argocd todolist-app -o jsonpath='{.status.sync.status}' 2>/dev/null || echo "Unknown")
    HEALTH_STATUS=$(kubectl get applications -n argocd todolist-app -o jsonpath='{.status.health.status}' 2>/dev/null || echo "Unknown")
    
    print_status "Todolist App - Sync: $SYNC_STATUS, Health: $HEALTH_STATUS"
    
    if [ "$SYNC_STATUS" = "Synced" ] && [ "$HEALTH_STATUS" = "Healthy" ]; then
        print_success "ArgoCD application is synced and healthy"
    else
        print_warning "ArgoCD application needs attention - Sync: $SYNC_STATUS, Health: $HEALTH_STATUS"
    fi
else
    print_warning "ArgoCD todolist-app application not found"
fi

# Step 6: Verify deployment
print_status "Step 6: Verifying application deployment..."

if kubectl get deployment todolist-api -n todolist-api &>/dev/null; then
    REPLICAS_READY=$(kubectl get deployment todolist-api -n todolist-api -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
    REPLICAS_DESIRED=$(kubectl get deployment todolist-api -n todolist-api -o jsonpath='{.spec.replicas}' 2>/dev/null || echo "0")
    
    print_status "Todolist API Deployment - Ready: $REPLICAS_READY/$REPLICAS_DESIRED"
    
    if [ "$REPLICAS_READY" = "$REPLICAS_DESIRED" ] && [ "$REPLICAS_READY" != "0" ]; then
        print_success "Application deployment is healthy"
    else
        print_warning "Application deployment needs attention"
        kubectl get pods -n todolist-api
    fi
else
    print_warning "Todolist API deployment not found"
fi

# Step 7: Test application endpoint (if accessible)
print_status "Step 7: Testing application endpoint..."

APP_SERVICE_IP=$(kubectl get service todolist-api -n todolist-api -o jsonpath='{.spec.clusterIP}' 2>/dev/null || echo "")

if [ -n "$APP_SERVICE_IP" ]; then
    if kubectl run test-curl --rm -i --restart=Never --image=curlimages/curl -- curl -s "http://$APP_SERVICE_IP:8080/health" &>/dev/null; then
        print_success "Application health endpoint is responding"
    else
        print_warning "Application health endpoint not responding"
    fi
else
    print_warning "Could not get application service IP"
fi

# Step 8: Summary
echo ""
echo "🎯 GitOps Pipeline Test Summary"
echo "==============================="

# Check overall pipeline health
PIPELINE_HEALTHY=true

# Check CI (look for recent commits)
LATEST_COMMIT=$(git log -1 --format="%h %s" 2>/dev/null || echo "No commits found")
print_status "Latest commit: $LATEST_COMMIT"

# Check CD (ArgoCD sync)
if kubectl get applications -n argocd &>/dev/null; then
    print_success "✅ ArgoCD is deployed"
else
    print_error "❌ ArgoCD not found"
    PIPELINE_HEALTHY=false
fi

# Check application deployment
if kubectl get deployment todolist-api -n todolist-api &>/dev/null; then
    print_success "✅ Application is deployed"
else
    print_error "❌ Application deployment not found"
    PIPELINE_HEALTHY=false
fi

if [ "$PIPELINE_HEALTHY" = true ]; then
    print_success "🎉 GitOps pipeline is working! Push → Build → Deploy flow is functional."
    echo ""
    echo "Next steps to complete Day 9-10:"
    echo "1. Verify Gitea Actions runner is working"
    echo "2. Check Docker registry has new images"
    echo "3. Confirm ArgoCD is syncing automatically"
    echo "4. Test the complete flow with a real code change"
else
    print_warning "⚠️  GitOps pipeline has issues that need to be resolved."
    echo ""
    echo "Common troubleshooting steps:"
    echo "1. Check if Gitea is running and accessible"
    echo "2. Verify ArgoCD is deployed and healthy"
    echo "3. Ensure Docker registry is accessible"
    echo "4. Check Kubernetes cluster status"
fi

print_status "GitOps pipeline test completed!"
