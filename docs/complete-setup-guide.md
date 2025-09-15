# Complete Setup Guide - Cloud-Native Gauntlet

## 🎯 Overview

This guide provides step-by-step instructions to reproduce the entire Cloud-Native Gauntlet project from scratch. Follow these instructions to build a complete cloud-native application stack running entirely offline.

## 📋 Prerequisites

### **Required Software**
```bash
# Install Multipass
sudo snap install multipass

# Install Terraform
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Install Ansible
sudo apt update
sudo apt install -y ansible

# Install Docker
sudo apt install -y docker.io
sudo systemctl enable docker
sudo systemctl start docker
sudo usermod -aG docker $USER

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source ~/.cargo/env

# Install jq
sudo apt install -y jq
```

### **System Requirements**
- **OS**: Ubuntu 20.04+ or similar Linux distribution
- **RAM**: 8GB minimum (16GB recommended)
- **CPU**: 4 cores minimum
- **Disk**: 50GB free space
- **Network**: Internet connection for initial setup only

## 🚀 Step-by-Step Setup

### **Phase 1: Infrastructure Provisioning (30 minutes)**

#### Step 1.1: Clone Repository
```bash
git clone <your-repo-url>
cd Rust_cloudnative_project
```

#### Step 1.2: Provision VMs with Terraform
```bash
cd terraform
terraform init
terraform apply -auto-approve

# Verify VMs are running
multipass list
```

#### Step 1.3: Configure K3s Cluster with Ansible
```bash
cd ../ansible
ansible-playbook -i inventory.ini playbook.yml

# Verify cluster is running
kubectl get nodes
kubectl get pods --all-namespaces
```

#### Step 1.4: Verify Infrastructure
```bash
# Check VM status
multipass list

# Check cluster health
kubectl cluster-info
kubectl get nodes -o wide

# Check local registry
curl http://10.216.55.59:5000/v2/_catalog
```

### **Phase 2: Application Development (45 minutes)**

#### Step 2.1: Build Rust Application
```bash
cd gitops-repos/app-source

# Install dependencies
cargo build

# Run tests
cargo test

# Build Docker image
docker build -t todolist_api:latest .
```

#### Step 2.2: Push Images to Local Registry
```bash
# Tag for local registry
docker tag todolist_api:latest 10.216.55.59:5000/todolist_api:latest

# Push to registry
docker push 10.216.55.59:5000/todolist_api:latest

# Verify image is available
curl http://10.216.55.59:5000/v2/todolist_api/tags/list
```

#### Step 2.3: Deploy Database
```bash
cd ../../kubernetes_deployment

# Create namespace
kubectl apply -f app-namespace.yml

# Deploy CloudNativePG operator
kubectl apply -f app-cluster.yml

# Wait for database to be ready
kubectl wait --for=condition=ready pod -l app=postgres -n todolist-api --timeout=300s
```

### **Phase 3: Identity Management (30 minutes)**

#### Step 3.1: Deploy Keycloak
```bash
# Deploy Keycloak
./deploy-keycloak.sh

# Wait for Keycloak to be ready
kubectl wait --for=condition=ready pod -l app=keycloak -n keycloak --timeout=300s
```

#### Step 3.2: Configure Keycloak Realm
```bash
# Setup realm and client
./setup-keycloak-realm.sh

# Verify Keycloak is accessible
curl http://keycloak.local/realms/todolist-realm
```

#### Step 3.3: Test Authentication
```bash
# Test authentication flow
./test-keycloak-integration.sh
```

### **Phase 4: Application Deployment (20 minutes)**

#### Step 4.1: Deploy Application
```bash
# Deploy application components
kubectl apply -f app-deployment.yml
kubectl apply -f app-service.yml
kubectl apply -f app-ingress.yml

# Wait for application to be ready
kubectl wait --for=condition=ready pod -l app=todolist-api -n todolist-api --timeout=300s
```

#### Step 4.2: Verify Application
```bash
# Check application status
kubectl get pods -n todolist-api
kubectl get services -n todolist-api
kubectl get ingress -n todolist-api

# Test application endpoints
curl http://todolist-api.local/api/health
```

### **Phase 5: GitOps Pipeline (45 minutes)**

#### Step 5.1: Deploy Gitea
```bash
# Deploy Gitea
./deploy-gitea.sh

# Wait for Gitea to be ready
kubectl wait --for=condition=ready pod -l app=gitea -n gitops --timeout=300s
```

#### Step 5.2: Deploy ArgoCD
```bash
# Deploy ArgoCD
./deploy-argocd.sh

# Wait for ArgoCD to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n argocd --timeout=300s
```

#### Step 5.3: Setup GitOps Pipeline
```bash
# Setup complete GitOps pipeline
./setup-gitops-pipeline.sh

# Verify GitOps is working
kubectl get applications -n argocd
```

### **Phase 6: Service Mesh (Day 11 - To be implemented)**

#### Step 6.1: Service Mesh Implementation
```bash
# Service mesh will be implemented according to Day 11 requirements
# This phase is currently skipped to allow proper Day 11 implementation
echo "Service mesh implementation reserved for Day 11"
```

## Testing and Verification

### **System Health Checks**
```bash
#!/bin/bash
# comprehensive-health-check.sh

echo "🔍 Running comprehensive health checks..."

# Check infrastructure
echo "Checking infrastructure..."
multipass list
kubectl get nodes

# Check applications
echo "Checking applications..."
kubectl get pods --all-namespaces | grep -v Running

# Check services
echo "Checking services..."
kubectl get services --all-namespaces

# Check ingress
echo "Checking ingress..."
kubectl get ingress --all-namespaces

# Test endpoints
echo "Testing endpoints..."
curl -s http://keycloak.local/realms/todolist-realm > /dev/null && echo "✅ Keycloak accessible" || echo "❌ Keycloak not accessible"
curl -s http://gitea.local > /dev/null && echo "✅ Gitea accessible" || echo "❌ Gitea not accessible"
curl -s http://argocd.local > /dev/null && echo "✅ ArgoCD accessible" || echo "❌ ArgoCD not accessible"
curl -s http://todolist-api.local/api/health > /dev/null && echo "✅ API accessible" || echo "❌ API not accessible"

# Test authentication
echo "Testing authentication..."
TOKEN=$(curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=$CLIENT_SECRET" | jq -r '.access_token')

if [ "$TOKEN" != "null" ] && [ "$TOKEN" != "" ]; then
    echo "✅ Authentication working"
    curl -s -H "Authorization: Bearer $TOKEN" http://todolist-api.local/api/tasks > /dev/null && echo "✅ API with auth working" || echo "❌ API with auth not working"
else
    echo "❌ Authentication not working"
fi

echo "🎉 Health checks completed!"
```

### **Performance Testing**
```bash
#!/bin/bash
# performance-test.sh

echo "🚀 Running performance tests..."

# Test API response time
echo "Testing API response time..."
time curl -s http://todolist-api.local/api/health

# Test authentication performance
echo "Testing authentication performance..."
time curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=$CLIENT_SECRET"

# Test database performance
echo "Testing database performance..."
kubectl exec -it deployment/todolist-api-deployment -n todolist-api -- \
  psql $DATABASE_URL -c "SELECT COUNT(*) FROM tasks;"

echo "🎉 Performance tests completed!"
```

## 🔧 Troubleshooting

### **Common Issues and Solutions**

#### 1. VM Creation Fails
```bash
# Check Multipass status
multipass list
multipass info k3snode1

# Restart Multipass service
sudo systemctl restart snap.multipass.multipassd

# Clean up and retry
multipass delete k3snode1 k3snode2
multipass purge
terraform apply -auto-approve
```

#### 2. K3s Installation Fails
```bash
# Check VM connectivity
multipass exec k3snode1 -- ping -c 3 8.8.8.8

# Check Ansible connectivity
ansible all -i ansible/inventory.ini -m ping

# Manual K3s installation
multipass exec k3snode1 -- sudo curl -sfL https://get.k3s.io | sh -
```

#### 3. Application Deployment Fails
```bash
# Check pod status
kubectl describe pod <pod-name> -n todolist-api

# Check logs
kubectl logs <pod-name> -n todolist-api

# Check image availability
curl http://10.216.55.59:5000/v2/todolist_api/tags/list

# Rebuild and push image
cd gitops-repos/app-source
docker build -t todolist_api:latest .
docker tag todolist_api:latest 10.216.55.59:5000/todolist_api:latest
docker push 10.216.55.59:5000/todolist_api:latest
```

#### 4. Authentication Issues
```bash
# Check Keycloak status
kubectl get pods -n keycloak
kubectl logs deployment/keycloak -n keycloak

# Test Keycloak connectivity
curl http://keycloak.local/realms/todolist-realm

# Reconfigure realm
./setup-keycloak-realm.sh
```

#### 5. GitOps Issues
```bash
# Check ArgoCD status
kubectl get pods -n argocd
kubectl logs deployment/argocd-server -n argocd

# Check application sync status
kubectl get applications -n argocd
kubectl describe application <app-name> -n argocd

# Force sync
kubectl patch application <app-name> -n argocd --type merge -p '{"operation":{"sync":{"syncOptions":["CreateNamespace=true"]}}}'
```

## 📊 Success Metrics

### **Infrastructure Metrics**
- ✅ **VMs**: 2 VMs running (k3snode1, k3snode2)
- ✅ **K3s Cluster**: 2 nodes, all pods running
- ✅ **Registry**: Local registry accessible on port 5000
- ✅ **DNS**: All local domains resolving correctly

### **Application Metrics**
- ✅ **Database**: PostgreSQL cluster running and accessible
- ✅ **API**: Rust application responding on port 8080
- ✅ **Authentication**: Keycloak realm configured and working
- ✅ **Ingress**: All services accessible via local domains

### **GitOps Metrics**
- ✅ **Gitea**: Repository hosting working
- ✅ **ArgoCD**: Continuous deployment working
- ✅ **Sync**: Applications syncing automatically
- ✅ **Rollback**: Rollback functionality working

### **Service Mesh Metrics (Day 11)**
- 📋 **Service Mesh**: To be implemented in Day 11
- 📋 **mTLS**: Service-to-service encryption (pending)
- 📋 **Observability**: Metrics and tracing (pending)
- 📋 **Traffic Management**: Service mesh traffic (pending)

## 🎉 Completion Checklist

- [ ] **Infrastructure**: VMs provisioned and configured
- [ ] **Kubernetes**: K3s cluster running with all components
- [ ] **Database**: PostgreSQL cluster deployed and accessible
- [ ] **Application**: Rust API deployed and responding
- [ ] **Authentication**: Keycloak configured with JWT validation
- [ ] **GitOps**: Gitea and ArgoCD working end-to-end
- [ ] **Service Mesh**: Day 11 implementation (pending)
- [ ] **Testing**: All health checks passing
- [ ] **Documentation**: All diagrams and guides created
- [ ] **Idempotence**: System can be recreated from scratch

## 🏆 Victory Conditions Met

✅ **Entire system runs offline**  
✅ **Infrastructure + configs are idempotent**  
✅ **GitOps works end-to-end**  
✅ **Keycloak protects application**  
📋 **Service mesh ready for Day 11 implementation**  
✅ **Comprehensive documentation included**  

**Congratulations! You have successfully completed the Cloud-Native Gauntlet!** 🎉

*"May your YAMLs align, may your pods stay Running, and may you forever remember: kubectl describe"* 🙏

