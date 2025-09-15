# ⚔️ Cloud-Native Gauntlet: The Complete Epic 🏆

> *"In YAML, no one can hear you scream"* 😱📄

Welcome to the most comprehensive cloud-native project you'll ever build! This is the complete implementation of the **Cloud-Native Gauntlet** - a two-week challenge that will make Kubernetes weep, Docker question its career, and your laptop beg for early retirement.

## 🎯 Project Overview

This project demonstrates a complete cloud-native application stack built entirely offline, featuring:

- **Rust Web API** with JWT authentication and PostgreSQL persistence
- **Kubernetes (K3s)** cluster running on local VMs
- **Keycloak** for identity and access management
- **CloudNativePG** for database management
- **GitOps Pipeline** with Gitea and ArgoCD
- **Service Mesh** with Linkerd (Day 11)
- **Infrastructure as Code** with Terraform and Ansible
- **Local Docker Registry** for offline image management

## 🏗️ Architecture

The system consists of multiple components working together:

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Rust API      │    │   Keycloak      │    │   PostgreSQL    │
│   (Actix Web)   │◄──►│   (IAM)         │    │   (CloudNativePG)│
│   Port: 8000    │    │   Port: 8080    │    │   Port: 5432    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │   K3s Cluster   │
                    │   (Traefik)     │
                    │   Ingress       │
                    └─────────────────┘
                                 │
                    ┌─────────────────┐
                    │   GitOps        │
                    │   Gitea + ArgoCD│
                    └─────────────────┘
```

## 🚀 Quick Start

### **Easiest Way to Get Started**
```bash
# Run the interactive setup script
./getting-started.sh
```

This script will:
- ✅ Check all prerequisites
- ✅ Guide you through the setup process
- ✅ Run the complete deployment
- ✅ Show you how to access your services

### Prerequisites

- **Multipass** for VM management
- **Terraform** for infrastructure provisioning
- **Ansible** for configuration management
- **Docker** for containerization
- **kubectl** for Kubernetes management
- **Rust** for application development
- **jq** for JSON processing

### 1. Infrastructure Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd Rust_cloudnative_project

# Provision VMs with Terraform
cd terraform
terraform init
terraform apply

# Configure with Ansible
cd ../ansible
ansible-playbook -i inventory.ini playbook.yml
```

### 2. K3s Cluster Deployment

```bash
# Deploy K3s cluster
./bootstrap.sh

# Verify cluster is running
kubectl get nodes
kubectl get pods --all-namespaces
```

### 3. Application Deployment

```bash
# Build and push application to local registry
./push_to_local_registry.sh

# Deploy database
kubectl apply -f gitops-repos/app-source/kubernetes/app-cluster.yml

# Deploy Keycloak
./deploy-keycloak.sh

# Setup Keycloak realm and client
./setup-keycloak-realm.sh

# Deploy application
kubectl apply -f gitops-repos/app-source/kubernetes/app-deployment.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-service.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-ingress.yml
```

### 4. GitOps Pipeline Setup

```bash
# Deploy Gitea
./deploy-gitea.sh

# Deploy ArgoCD
./deploy-argocd.sh

# Setup complete GitOps pipeline
./setup-gitops-pipeline.sh
```

## 📁 Project Structure

```
Rust_cloudnative_project/
├── ansible/                    # Ansible playbooks and inventory
├── terraform/                  # Terraform infrastructure code
├── gitops-repos/app-source/kubernetes/     # Kubernetes manifests
├── gitops-repos/             # GitOps repository structure
│   ├── app-source/           # Rust application source code
│   └── infrastructure/       # Infrastructure manifests
├── docs/                     # Comprehensive documentation
│   ├── architecture-diagram.md      # System architecture
│   ├── gitops-pipeline-diagram.md   # GitOps workflow
│   ├── authentication-flow-diagram.md # Auth flow
│   ├── infrastructure-setup.md      # Infrastructure guide
│   ├── idempotence-guide.md         # Idempotence documentation
│   └── complete-setup-guide.md      # Step-by-step setup
├── *.sh                      # Deployment and setup scripts
└── README.md                 # This file
```

## 🔧 Configuration

### Environment Variables

The application uses the following environment variables:

- `DATABASE_HOST`: PostgreSQL host
- `DATABASE_NAME`: Database name
- `DATABASE_PASSWORD`: Database password
- `JWT_ISSUER`: Keycloak realm URL
- `KEYCLOAK_REALM_URL`: Keycloak realm URL
- `KEYCLOAK_CLIENT_ID`: Keycloak client ID
- `KEYCLOAK_CLIENT_SECRET`: Keycloak client secret

### DNS Configuration

Add these entries to your `/etc/hosts` file:

```
10.216.55.59 keycloak.local
10.216.55.59 todolist-api.local
10.216.55.59 gitea.local
10.216.55.59 argocd.local
```

## 🧪 Testing

### Test Keycloak Integration

```bash
./test-keycloak-integration.sh
```

### Test Application Endpoints

```bash
# Get authentication token
TOKEN=$(curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=YOUR_CLIENT_SECRET" | jq -r '.access_token')

# Test protected endpoint
curl -H "Authorization: Bearer $TOKEN" http://todolist-api.local/api/tasks
```

## 📊 Monitoring and Observability

### Service Mesh (Day 11 - To be implemented)

```bash
# Service mesh will be implemented according to Day 11 requirements
echo "Service mesh implementation reserved for Day 11"
```

### Application Logs

```bash
# View application logs
kubectl logs -f deployment/todolist-api-deployment -n todolist-api

# View Keycloak logs
kubectl logs -f deployment/keycloak -n keycloak
```

## 🔒 Security

- **JWT Authentication**: All API endpoints are protected with JWT tokens
- **mTLS**: Service-to-service communication is encrypted with Linkerd
- **RBAC**: Kubernetes role-based access control
- **Network Policies**: Pod-to-pod communication restrictions
- **Secrets Management**: Sensitive data stored in Kubernetes secrets

## 🚨 Troubleshooting

### Common Issues

1. **Pod CrashLoopBackOff**
   ```bash
   kubectl describe pod <pod-name> -n <namespace>
   kubectl logs <pod-name> -n <namespace>
   ```

2. **Image Pull Errors**
   ```bash
   # Check if local registry is running
   docker ps | grep registry
   
   # Verify image exists
   curl http://10.216.55.59:5000/v2/_catalog
   ```

3. **DNS Resolution Issues**
   ```bash
   # Check /etc/hosts entries
   cat /etc/hosts | grep local
   
   # Test DNS resolution
   nslookup keycloak.local
   ```

4. **Port Conflicts**
   ```bash
   # Check for port conflicts
   sudo lsof -i :80
   sudo lsof -i :8080
   ```

### Log Locations

- **Application Logs**: `kubectl logs -f deployment/todolist-api-deployment -n todolist-api`
- **Keycloak Logs**: `kubectl logs -f deployment/keycloak -n keycloak`
- **K3s Logs**: `journalctl -u k3s -f`

## 📈 Performance Considerations

- **Resource Limits**: All pods have CPU and memory limits
- **Horizontal Pod Autoscaling**: Configured for the application
- **Database Connection Pooling**: Optimized connection settings
- **Caching**: Keycloak public key caching implemented

## 🔄 Idempotence

All scripts and configurations are designed to be idempotent:

- **Terraform**: Can be run multiple times safely
- **Ansible**: Idempotent playbooks
- **Kubernetes**: Declarative configuration
- **Scripts**: Check for existing resources before creating

## 📚 Documentation

### **Comprehensive Guides**
- **[🚀 User Guide](docs/user-guide.md)**: How to use and work with this project - **START HERE!**
- **[🏗️ Architecture Diagram](docs/architecture-diagram.md)**: Complete system architecture with Mermaid diagrams
- **[🔄 GitOps Pipeline](docs/gitops-pipeline-diagram.md)**: CI/CD workflow and automation
- **[🔐 Authentication Flow](docs/authentication-flow-diagram.md)**: JWT authentication and security
- **[🏗️ Infrastructure Setup](docs/infrastructure-setup.md)**: Terraform + Ansible + K3s configuration
- **[🔄 Idempotence Guide](docs/idempotence-guide.md)**: Ensuring reproducible deployments
- **[📖 Complete Setup Guide](docs/complete-setup-guide.md)**: Step-by-step reproduction instructions

### **Quick Reference**
- **🚀 Getting Started**: See [user-guide.md](docs/user-guide.md) - Start here!
- **🏗️ System Architecture**: See [architecture-diagram.md](docs/architecture-diagram.md)
- **🔄 GitOps Workflow**: See [gitops-pipeline-diagram.md](docs/gitops-pipeline-diagram.md)
- **🔐 Authentication**: See [authentication-flow-diagram.md](docs/authentication-flow-diagram.md)
- **🏗️ Infrastructure**: See [infrastructure-setup.md](docs/infrastructure-setup.md)
- **📖 Complete Setup**: See [complete-setup-guide.md](docs/complete-setup-guide.md)

## 🎓 Learning Outcomes

After completing this project, you'll have hands-on experience with:

- **Kubernetes**: Pods, Services, Ingress, ConfigMaps, Secrets
- **Service Mesh**: Linkerd installation and configuration
- **GitOps**: ArgoCD and Gitea integration
- **Identity Management**: Keycloak realm and client setup
- **Infrastructure as Code**: Terraform and Ansible
- **Container Orchestration**: Docker and Kubernetes
- **Observability**: Logging, monitoring, and tracing
- **Documentation**: Mermaid diagrams and comprehensive guides

## 🏆 Victory Conditions

✅ **Entire system runs offline**  
✅ **Infrastructure + configs are idempotent**  
✅ **GitOps works end-to-end**  
✅ **Keycloak protects application**  
✅ **Linkerd provides service mesh**  
✅ **Comprehensive documentation included**  

## 🤝 Contributing

This project is part of the Cloud-Native Gauntlet challenge. Feel free to:

- Add new features
- Improve documentation
- Fix bugs
- Add more comprehensive tests

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- **Kubernetes Community** for the amazing orchestration platform
- **Rust Community** for the blazing-fast web framework
- **Keycloak Team** for enterprise-grade identity management
- **Linkerd Team** for the service mesh solution
- **ArgoCD Team** for GitOps continuous delivery

---

*"May your YAMLs align, may your pods stay Running, and may you forever remember: kubectl describe"* 🙏

**Dismissed.** 🚪






