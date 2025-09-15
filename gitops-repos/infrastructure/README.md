# 🏗️ Infrastructure Repository - Cloud-Native Gauntlet

> **GitOps Infrastructure Manifests for the Complete Cloud-Native Stack**

This repository contains all infrastructure-related Kubernetes manifests that are managed by ArgoCD as part of the Cloud-Native Gauntlet challenge.

## 📋 **Repository Purpose**

According to **Day 9-10: Embrace the GitOps Curse**, this `infrastructure` repository contains:
- Infrastructure components that ArgoCD syncs
- Platform services (Keycloak, Gitea, ArgoCD, Linkerd)
- Database infrastructure (CloudNativePG)
- Networking and security configurations

## 📁 **Directory Structure**

```
infrastructure/
├── README.md                    # This file
├── argocd/                      # ArgoCD GitOps Controller
│   ├── argocd-core-min.yml      # Core ArgoCD components
│   ├── argocd-crds-min.yml      # Custom Resource Definitions
│   ├── argocd-namespace.yml     # ArgoCD namespace
│   ├── argocd-rbac.yml          # Role-based access control
│   ├── argocd-config.yml        # ArgoCD configuration
│   ├── argocd-secret.yml        # ArgoCD secrets
│   └── argocd-ingress.yml       # ArgoCD web UI access
├── cnpg/                        # CloudNativePG Database
│   ├── cnpg-operator.yml        # PostgreSQL operator
│   └── app-cluster.yml          # TodoList database cluster
├── keycloak/                    # Identity & Access Management
│   ├── keycloak-namespace.yaml  # Keycloak namespace
│   ├── keycloak-deployment.yaml # Keycloak application
│   ├── keycloak-cluster.yaml    # Keycloak clustering
│   └── keycloak-ingress.yaml    # Keycloak web access
├── gitea/                       # Git Server for GitOps
│   ├── gitea-namespace.yml      # Gitea namespace
│   ├── gitea-deployment.yml     # Gitea application
│   ├── gitea-persistent-deployment.yml # Gitea with persistent storage
│   └── gitea-ingress.yml        # Gitea web access
├── service-mesh/                # Service Mesh (Day 11 - to be implemented)
│   └── (Service mesh components will be added in Day 11)
└── GitOps Application Manifests:
    ├── argocd-apps.yml          # ArgoCD application definitions
    ├── cnpg-cluster.yml         # Database cluster config
    ├── db-secret.yml            # Database credentials
    ├── gitops-rbac.yml          # GitOps permissions
    ├── gitops-sync.yml          # GitOps synchronization
    ├── namespace.yml            # Application namespaces
    └── todolist-app.yml         # TodoList application config
```

## 🎯 **Infrastructure Components**

### **🔐 Identity & Access Management**
- **Keycloak**: JWT token provider and user management
- **RBAC**: Kubernetes role-based access control
- **Secrets**: Secure credential management

### **🗄️ Database Infrastructure**
- **CloudNativePG**: PostgreSQL operator for Kubernetes
- **Database Cluster**: High-availability PostgreSQL setup
- **Persistent Storage**: Data persistence across pod restarts

### **🔄 GitOps Pipeline**
- **ArgoCD**: Continuous deployment controller
- **Gitea**: Self-hosted Git server
- **Application Sync**: Automated deployment from Git

### **🕸️ Service Mesh (Day 11)**
- **Service Mesh**: To be implemented according to Day 11 requirements
- **mTLS**: Encryption between services
- **Observability**: Traffic metrics and monitoring

## 🚀 **Deployment Order**

### **Phase 1: Core Infrastructure**
```bash
# 1. Namespaces
kubectl apply -f namespace.yml

# 2. Database Infrastructure
kubectl apply -f cnpg/cnpg-operator.yml
kubectl apply -f cnpg/app-cluster.yml
kubectl apply -f db-secret.yml
```

### **Phase 2: Identity & Security**
```bash
# 3. Keycloak Identity Provider
kubectl apply -f keycloak/

# 4. RBAC Configuration
kubectl apply -f gitops-rbac.yml
```

### **Phase 3: GitOps Platform**
```bash
# 5. Gitea Git Server
kubectl apply -f gitea/

# 6. ArgoCD GitOps Controller
kubectl apply -f argocd/

# 7. ArgoCD Applications
kubectl apply -f argocd-apps.yml
kubectl apply -f todolist-app.yml
```

### **Phase 4: Service Mesh (Day 11)**
```bash
# 8. Service Mesh Implementation (Day 11)
# Service mesh components will be implemented according to Day 11 requirements

# 9. GitOps Synchronization
kubectl apply -f gitops-sync.yml
```

## 🏆 **Cloud-Native Gauntlet Compliance**

### **✅ Day 6-7: Database & Deployment**
- CloudNativePG operator and cluster ✅
- Secrets and ConfigMaps ✅
- Persistent storage configuration ✅

### **✅ Day 8: Bow Before Keycloak**
- Keycloak deployment with storage ✅
- Realm and client configuration ✅
- Ingress at `keycloak.local` ✅

### **✅ Day 9-10: Embrace the GitOps Curse**
- Gitea installation at `gitea.local` ✅
- ArgoCD GitOps pipeline ✅
- Infrastructure repository structure ✅

### **📋 Day 11: Enter the Mesh (To be implemented)**
- Service mesh implementation (pending)
- Namespace injection configuration (pending)
- mTLS and observability (pending)

---

**This infrastructure repository is the backbone of the Cloud-Native Gauntlet project, providing all platform services needed for the complete cloud-native application stack.**

*"Infrastructure as Code: Because clicking buttons is for amateurs!"* 🏗️⚡
