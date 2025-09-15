# GitOps Pipeline Diagram

```mermaid
graph TB
    %% Developer Workflow
    subgraph "Developer Workflow"
        DEV[👨‍💻 Developer]
        LOCAL[💻 Local Development]
        BUILD[🔨 Build & Test]
    end

    %% GitOps Repositories
    subgraph "GitOps Repositories"
        subgraph "app-source Repository"
            APP_CODE[📝 Rust Source Code]
            APP_DOCKERFILE[🐳 Dockerfile]
            APP_K8S[📋 K8s Manifests]
            APP_CI[⚙️ CI Configuration]
        end
        
        subgraph "infrastructure Repository"
            INFRA_NAMESPACES[📁 Namespaces]
            INFRA_KEYCLOAK[🔐 Keycloak Config]
            INFRA_DB[🗄️ Database Config]
            INFRA_MONITORING[📊 Monitoring Config]
            INFRA_ARGOCD[🔄 ArgoCD Apps]
        end
    end

    %% Git Hosting
    subgraph "Gitea (gitea.local:3000)"
        GITEA_APP[📦 app-source Repo]
        GITEA_INFRA[📦 infrastructure Repo]
        GITEA_ACTIONS[⚡ Gitea Actions]
    end
    
    %% CI/CD Pipeline
    subgraph "CI/CD Pipeline"
        subgraph "Continuous Integration"
            CI_TRIGGER[🚀 Push Trigger]
            CI_BUILD[🔨 Docker Build]
            CI_TEST[🧪 Unit Tests]
            CI_PUSH[📤 Push to Registry]
        end
        
        subgraph "Continuous Deployment"
            CD_SYNC[🔄 ArgoCD Sync]
            CD_DEPLOY[🚀 K8s Deploy]
            CD_ROLLBACK[↩️ Auto Rollback]
        end
    end

    %% Container Registry
    subgraph "Local Registry (10.216.55.59:5000)"
        REGISTRY[📦 Docker Images]
        REGISTRY_APP[🦀 todolist_api:latest]
        REGISTRY_KEYCLOAK[🔐 keycloak:latest]
    end

    %% Kubernetes Cluster
    subgraph "K3s Cluster"
        subgraph "Application Namespace"
            K8S_APP[🦀 TodoList API Pod]
            K8S_SVC[🔗 Service]
            K8S_INGRESS[🚪 Ingress]
        end
        
        subgraph "Infrastructure Namespace"
            K8S_KEYCLOAK[🔐 Keycloak Pod]
            K8S_DB[🗄️ PostgreSQL Pod]
            K8S_ARGOCD[🔄 ArgoCD Pod]
        end
    end

    %% ArgoCD
    subgraph "ArgoCD (argocd.local:8080)"
        ARGOCD_SERVER[🔄 ArgoCD Server]
        ARGOCD_APP[📱 Application]
        ARGOCD_SYNC[🔄 Sync Policy]
    end

    %% Monitoring & Observability
    subgraph "Observability"
        LINKERD_VIZ[📊 Linkerd Viz]
        K8S_LOGS[📝 Pod Logs]
        METRICS[📈 Metrics]
    end

    %% Development Flow
    DEV --> LOCAL
    LOCAL --> BUILD
    BUILD --> APP_CODE

    %% Code Repository Flow
    APP_CODE --> GITEA_APP
    APP_DOCKERFILE --> GITEA_APP
    APP_K8S --> GITEA_APP
    APP_CI --> GITEA_APP

    %% Infrastructure Repository Flow
    INFRA_NAMESPACES --> GITEA_INFRA
    INFRA_KEYCLOAK --> GITEA_INFRA
    INFRA_DB --> GITEA_INFRA
    INFRA_MONITORING --> GITEA_INFRA
    INFRA_ARGOCD --> GITEA_INFRA

    %% CI Pipeline Flow
    GITEA_APP --> CI_TRIGGER
    CI_TRIGGER --> GITEA_ACTIONS
    GITEA_ACTIONS --> CI_BUILD
    CI_BUILD --> CI_TEST
    CI_TEST --> CI_PUSH
    CI_PUSH --> REGISTRY_APP

    %% CD Pipeline Flow
    GITEA_INFRA --> ARGOCD_SERVER
    ARGOCD_SERVER --> ARGOCD_APP
    ARGOCD_APP --> ARGOCD_SYNC
    ARGOCD_SYNC --> CD_SYNC
    CD_SYNC --> CD_DEPLOY
    CD_DEPLOY --> K8S_APP

    %% Registry to Cluster
    REGISTRY_APP --> K8S_APP
    REGISTRY_KEYCLOAK --> K8S_KEYCLOAK

    %% Observability
    K8S_APP --> LINKERD_VIZ
    K8S_APP --> K8S_LOGS
    K8S_APP --> METRICS

    %% Rollback Flow
    CD_DEPLOY -.->|On Failure| CD_ROLLBACK
    CD_ROLLBACK -.-> K8S_APP
    
    %% Styling
    classDef devClass fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef repoClass fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef cicdClass fill:#e8f5e8,stroke:#1b5e20,stroke-width:2px
    classDef k8sClass fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef registryClass fill:#e3f2fd,stroke:#0d47a1,stroke-width:2px
    classDef obsClass fill:#fce4ec,stroke:#880e4f,stroke-width:2px

    class DEV,LOCAL,BUILD devClass
    class APP_CODE,APP_DOCKERFILE,APP_K8S,APP_CI,INFRA_NAMESPACES,INFRA_KEYCLOAK,INFRA_DB,INFRA_MONITORING,INFRA_ARGOCD,GITEA_APP,GITEA_INFRA repoClass
    class CI_TRIGGER,CI_BUILD,CI_TEST,CI_PUSH,CD_SYNC,CD_DEPLOY,CD_ROLLBACK,GITEA_ACTIONS,ARGOCD_SERVER,ARGOCD_APP,ARGOCD_SYNC cicdClass
    class K8S_APP,K8S_SVC,K8S_INGRESS,K8S_KEYCLOAK,K8S_DB,K8S_ARGOCD k8sClass
    class REGISTRY,REGISTRY_APP,REGISTRY_KEYCLOAK registryClass
    class LINKERD_VIZ,K8S_LOGS,METRICS obsClass
```

## GitOps Pipeline Stages

### 🔄 **Stage 1: Code Development**
- Developer writes Rust code locally
- Code includes Dockerfile and Kubernetes manifests
- Local testing with Docker containers

### 📦 **Stage 2: Repository Management**
- **app-source**: Contains application code, Dockerfile, and app-specific K8s manifests
- **infrastructure**: Contains all infrastructure components (Keycloak, DB, ArgoCD configs)
- Both repositories hosted on Gitea for offline operation

### ⚡ **Stage 3: Continuous Integration**
- **Trigger**: Push to app-source repository
- **Build**: Docker image creation with multi-stage builds
- **Test**: Unit tests and integration tests
- **Push**: Images pushed to local Docker registry

### 🚀 **Stage 4: Continuous Deployment**
- **ArgoCD Sync**: Monitors infrastructure repository
- **Application Deployment**: Deploys updated application manifests
- **Health Checks**: Verifies deployment success
- **Rollback**: Automatic rollback on deployment failure

### 📊 **Stage 5: Observability**
- **Linkerd Viz**: Service mesh observability
- **Pod Logs**: Application and infrastructure logging
- **Metrics**: Performance and health metrics

## Key GitOps Principles

### ✅ **Declarative Configuration**
- All desired state defined in YAML manifests
- Version controlled in Git repositories
- Immutable infrastructure definitions

### 🔄 **Automated Synchronization**
- ArgoCD continuously monitors Git repositories
- Automatic deployment on configuration changes
- Drift detection and correction

### 🔒 **Security & Compliance**
- All changes tracked in Git history
- RBAC controls on repository access
- Immutable container images

### 🚀 **Fast Recovery**
- Git as single source of truth
- Quick rollback to previous working state
- Disaster recovery from Git history