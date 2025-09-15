# User Guide - How to Use This Project

## 🎯 What This Project Does

This Cloud-Native Gauntlet project demonstrates a **complete cloud-native application stack** running entirely offline. It's designed to teach you how to build, deploy, and manage a production-ready system using modern DevOps practices.

### **What You'll Learn**
- How to build a Rust web API with authentication
- How to deploy applications to Kubernetes
- How to implement GitOps (Git-based operations)
- How to secure applications with identity management
- How to monitor applications with service mesh
- How to manage infrastructure with code

## 🚀 Quick Start (30 minutes)

### **Step 1: Prerequisites Check**
```bash
# Check if you have the required tools
which multipass || echo "❌ Install Multipass: sudo snap install multipass"
which terraform || echo "❌ Install Terraform: https://terraform.io/downloads"
which ansible || echo "❌ Install Ansible: sudo apt install ansible"
which docker || echo "❌ Install Docker: sudo apt install docker.io"
which kubectl || echo "❌ Install kubectl: https://kubernetes.io/docs/tasks/tools/"
which rustc || echo "❌ Install Rust: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
```

### **Step 2: Clone and Setup**
```bash
# Clone the project
git clone <your-repo-url>
cd Rust_cloudnative_project

# Make scripts executable
chmod +x *.sh

# Run the complete setup (this will take 30-45 minutes)
./bootstrap.sh
```

### **Step 3: Verify Everything Works**
```bash
# Check if all services are running
kubectl get pods --all-namespaces

# Test the application
curl http://todolist-api.local/api/health

# Test authentication
./test-keycloak-integration.sh
```

## 📚 Understanding the Project Structure

### **What Each Directory Contains**

```
Rust_cloudnative_project/
├── terraform/              # Creates VMs (k3snode1, k3snode2)
├── ansible/               # Configures K3s cluster
├── gitops-repos/          # Application source code
│   ├── app-source/        # Rust API code
│   └── infrastructure/    # Kubernetes configurations
├── gitops-repos/app-source/kubernetes/ # K8s manifests for deployment
├── docs/                  # All documentation
└── *.sh                   # Setup and deployment scripts
```

### **How Components Work Together**

1. **Terraform** creates 2 VMs using Multipass
2. **Ansible** installs K3s (Kubernetes) on the VMs
3. **Docker** builds your Rust application
4. **Kubernetes** runs your application, database, and services
5. **Keycloak** handles user authentication
6. **Gitea** hosts your code repositories
7. **ArgoCD** automatically deploys changes
8. **Linkerd** provides security and monitoring

## 🛠️ Common Tasks

### **Adding a New Feature to Your API**

1. **Edit the Rust code**:
   ```bash
   cd gitops-repos/app-source/src
   # Edit routes.rs, models.rs, etc.
   ```

2. **Test locally**:
   ```bash
   cd gitops-repos/app-source
   cargo test
   cargo run
   ```

3. **Build and deploy**:
   ```bash
   # Build new Docker image
   docker build -t todolist_api:latest .
   docker tag todolist_api:latest 10.216.55.59:5000/todolist_api:latest
   docker push 10.216.55.59:5000/todolist_api:latest
   
   # Restart the deployment
   kubectl rollout restart deployment/todolist-api-deployment -n todolist-api
   ```

### **Adding a New User to Keycloak**

1. **Access Keycloak admin**:
   ```bash
   # Open browser to: http://keycloak.local/admin
   # Username: admin
   # Password: (check the setup script output)
   ```

2. **Create user**:
   - Go to Users → Add User
   - Fill in username, email, etc.
   - Go to Credentials → Set Password

### **Viewing Application Logs**

```bash
# View API logs
kubectl logs -f deployment/todolist-api-deployment -n todolist-api

# View Keycloak logs
kubectl logs -f deployment/keycloak -n keycloak

# View all logs
kubectl logs --all-containers=true --all-namespaces=true
```

### **Scaling Your Application**

```bash
# Scale to 3 replicas
kubectl scale deployment todolist-api-deployment --replicas=3 -n todolist-api

# Check scaling status
kubectl get pods -n todolist-api
```

## 🔍 Troubleshooting Guide

### **Problem: "Connection refused" errors**

**Solution**: Check if services are running
```bash
# Check pod status
kubectl get pods --all-namespaces

# Check service endpoints
kubectl get endpoints --all-namespaces

# Check ingress
kubectl get ingress --all-namespaces
```

### **Problem: "Image pull failed"**

**Solution**: Check local registry
```bash
# Check if registry is running
curl http://10.216.55.59:5000/v2/_catalog

# Rebuild and push image
cd gitops-repos/app-source
docker build -t todolist_api:latest .
docker tag todolist_api:latest 10.216.55.59:5000/todolist_api:latest
docker push 10.216.55.59:5000/todolist_api:latest
```

### **Problem: "Authentication failed"**

**Solution**: Check Keycloak configuration
```bash
# Test Keycloak connectivity
curl http://keycloak.local/realms/todolist-realm

# Check Keycloak logs
kubectl logs deployment/keycloak -n keycloak

# Reconfigure realm
./setup-keycloak-realm.sh
```

### **Problem: "Database connection failed"**

**Solution**: Check PostgreSQL status
```bash
# Check database pods
kubectl get pods -n todolist-api | grep postgres

# Check database logs
kubectl logs -l app=postgres -n todolist-api

# Test database connection
kubectl exec -it deployment/todolist-api-deployment -n todolist-api -- \
  psql $DATABASE_URL -c "SELECT 1;"
```

## 📊 Monitoring Your Application

### **Check System Health**
```bash
# Overall system status
kubectl get nodes
kubectl get pods --all-namespaces

# Resource usage
kubectl top nodes
kubectl top pods --all-namespaces

# Service status
kubectl get services --all-namespaces
```

### **View Service Mesh Metrics (Day 11)**
```bash
# Service mesh implementation will be added in Day 11
# according to the Cloud-Native Gauntlet requirements
echo "Service mesh metrics will be available after Day 11 implementation"
```

### **Application Metrics**
```bash
# Check API health
curl http://todolist-api.local/api/health

# Test authentication
TOKEN=$(curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=$CLIENT_SECRET" | jq -r '.access_token')

# Test protected endpoint
curl -H "Authorization: Bearer $TOKEN" http://todolist-api.local/api/tasks
```

## 🔄 Making Changes

### **Development Workflow**

1. **Make changes** to your code in `gitops-repos/app-source/`
2. **Test locally** with `cargo test` and `cargo run`
3. **Build and push** new Docker image
4. **Deploy** using `kubectl rollout restart`
5. **Verify** the changes work

### **GitOps Workflow**

1. **Commit changes** to your Git repository
2. **Push** to Gitea (or your Git server)
3. **ArgoCD automatically syncs** the changes
4. **Monitor** the deployment in ArgoCD UI

## 🎓 Learning Path

### **Beginner Level**
1. Start with the [Complete Setup Guide](complete-setup-guide.md)
2. Understand the [Architecture Diagram](architecture-diagram.md)
3. Follow the [User Guide](user-guide.md) (this document)

### **Intermediate Level**
1. Study the [Infrastructure Setup](infrastructure-setup.md)
2. Learn about [GitOps Pipeline](gitops-pipeline-diagram.md)
3. Understand [Authentication Flow](authentication-flow-diagram.md)

### **Advanced Level**
1. Master [Idempotence Guide](idempotence-guide.md)
2. Customize the infrastructure
3. Add new features and services

## 🆘 Getting Help

### **Documentation Resources**
- **Main README**: Project overview and quick start
- **Architecture Diagram**: Visual system overview
- **Complete Setup Guide**: Step-by-step reproduction
- **Infrastructure Setup**: Detailed infrastructure documentation
- **Idempotence Guide**: Understanding reproducible deployments

### **Common Commands Reference**
```bash
# Infrastructure
terraform plan                    # Check what Terraform will do
terraform apply                   # Apply infrastructure changes
ansible-playbook -i inventory.ini playbook.yml  # Configure cluster

# Kubernetes
kubectl get pods --all-namespaces # List all pods
kubectl describe pod <pod-name>   # Get detailed pod info
kubectl logs <pod-name>           # View pod logs
kubectl apply -f <file>           # Apply configuration

# Application
cargo test                        # Run Rust tests
cargo run                         # Run Rust application
docker build -t <image> .         # Build Docker image
docker push <image>               # Push to registry

# Monitoring
kubectl top pods                  # Resource usage
# Service mesh status (Day 11)
curl <endpoint>                   # Test HTTP endpoints
```

## 🎉 Success Indicators

You know the project is working correctly when:

✅ **All pods are running**: `kubectl get pods --all-namespaces` shows all pods as "Running"  
✅ **API responds**: `curl http://todolist-api.local/api/health` returns success  
✅ **Authentication works**: You can get JWT tokens from Keycloak  
✅ **Database connects**: API can read/write to PostgreSQL  
✅ **GitOps syncs**: ArgoCD shows applications as "Synced"  
📋 **Service mesh**: To be implemented in Day 11  

## 🚀 Next Steps

Once you have the basic system running:

1. **Add new features** to your Rust API
2. **Implement monitoring** with Prometheus and Grafana
3. **Add more services** to your cluster
4. **Implement backup strategies** for your data
5. **Scale the system** to handle more load
6. **Add security policies** and network policies

**Congratulations! You now have a complete cloud-native application stack running on your local machine!** 🎉

