# Cloud-Native Gauntlet Deployment Scripts

This directory contains organized deployment scripts for the complete Cloud-Native Gauntlet project.

## 🚀 Quick Start

Deploy the entire stack with one command:

```bash
./deploy-all.sh
```

## 📁 Structure

```
scripts/
├── deploy-all.sh           # Master deployment orchestrator
├── services/               # Individual service deployment scripts
│   ├── deploy-cnpg.sh     # CloudNativePG PostgreSQL Database
│   ├── deploy-keycloak.sh # Keycloak Identity Provider
│   ├── deploy-gitea.sh    # Gitea Git Server
│   ├── deploy-argocd.sh   # ArgoCD GitOps Platform
│   ├── deploy-todolist.sh # TodoList Rust Application
│   └── deploy-linkerd.sh  # Linkerd Service Mesh
├── common/
│   └── utils.sh           # Shared utilities and functions
├── day11/                 # Day 11 specific Linkerd scripts
└── deploy/                # Legacy deployment scripts (kept for compatibility)
```

## 🔧 Individual Service Deployment

Deploy services individually:

```bash
# Database infrastructure
./services/deploy-cnpg.sh

# Identity provider
./services/deploy-keycloak.sh

# Git server
./services/deploy-gitea.sh

# GitOps platform
./services/deploy-argocd.sh

# Main application
./services/deploy-todolist.sh

# Service mesh (deploy last)
./services/deploy-linkerd.sh
```

## 📋 Deployment Order

Services must be deployed in this order due to dependencies:

1. **CNPG** - Database infrastructure
2. **Keycloak** - Identity provider
3. **Gitea** - Git server
4. **ArgoCD** - GitOps platform
5. **TodoList** - Main application
6. **Linkerd** - Service mesh (meshes existing services)

## 🌐 Service Access

After deployment, services are accessible at:

- **Keycloak**: http://keycloak.local
- **Gitea**: http://gitea.local
- **ArgoCD**: http://argocd.local
- **TodoList API**: http://todolist.local
- **Linkerd Dashboard**: http://localhost:50750

## 🔍 Monitoring Commands

```bash
# Check all pods
kubectl get pods -A

# Check service mesh status
export PATH=$PATH:/home/usherking/.linkerd2/bin
linkerd check
linkerd viz stat deployments --all-namespaces

# View service logs
kubectl logs -f deployment/todolist-api -n todolist-api
kubectl logs -f deployment/keycloak -n keycloak

# Restart a service
kubectl rollout restart deployment/todolist-api -n todolist-api
```

## 🛠️ Common Utilities

The `common/utils.sh` file provides shared functions:

- Logging functions (`log_info`, `log_success`, `log_warning`, `log_error`)
- Kubernetes helpers (`check_kubectl`, `check_namespace`, `wait_for_pods`)
- Service status checking (`get_service_status`)
- User confirmation prompts (`confirm_action`)

## 🔧 Troubleshooting

### Service Not Starting
```bash
# Check pod status
kubectl get pods -n <namespace>

# View pod logs
kubectl logs <pod-name> -n <namespace>

# Describe pod for events
kubectl describe pod <pod-name> -n <namespace>
```

### Database Connection Issues
```bash
# Check CNPG cluster status
kubectl get cluster postgres -n todolist-api

# Check database secrets
kubectl get secret postgres-app -n todolist-api -o yaml
```

### Service Mesh Issues
```bash
# Check Linkerd health
linkerd check

# Verify sidecar injection
kubectl get pods -o wide --all-namespaces | grep "2/2"

# Check mTLS status
linkerd viz edges po --all-namespaces
```

## 📚 Legacy Scripts

The `deploy/` directory contains legacy deployment scripts that are kept for compatibility:

- `deploy-all-pods.sh` - Original monolithic deployment script
- Individual service scripts - Replaced by new modular scripts in `services/`
- Setup and configuration scripts - Still used by new service scripts

## 🎯 Best Practices

1. **Always run `deploy-all.sh`** for complete deployments
2. **Check prerequisites** before deployment (kubectl access, cluster health)
3. **Monitor logs** during deployment for early issue detection
4. **Verify each service** before proceeding to the next
5. **Use individual scripts** for debugging specific services

## 🏆 Cloud-Native Gauntlet Days

This deployment covers all Cloud-Native Gauntlet challenge days:

- **Days 1-3**: Infrastructure and Kubernetes setup
- **Day 4**: Database with CloudNativePG
- **Day 5**: Identity management with Keycloak
- **Day 6**: Git server with Gitea
- **Day 7**: GitOps with ArgoCD
- **Day 8-10**: Application deployment and CI/CD
- **Day 11**: Service mesh with Linkerd
- **Day 12**: Monitoring and observability (integrated)

Your complete cloud-native stack is production-ready! 🚀
