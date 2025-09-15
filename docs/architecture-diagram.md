# System Architecture Diagram

```mermaid
graph TB
    %% External Access Layer
    subgraph "External Access"
        USER[👤 User]
        BROWSER[🌐 Browser]
    end

    %% Load Balancer / Ingress Layer
    subgraph "K3s Cluster - k3snode1 (10.216.55.59)"
        subgraph "Traefik Ingress"
            INGRESS[🚪 Traefik Ingress Controller]
        end
        
        %% Application Layer
        subgraph "Application Namespace (todolist-api)"
            APP[🦀 Rust TodoList API<br/>Port: 8080]
            APP_SVC[🔗 todolist-api Service]
        end
        
        %% Identity Management
        subgraph "Keycloak Namespace"
            KEYCLOAK[🔐 Keycloak<br/>Port: 8080]
            KC_SVC[🔗 keycloak Service]
        end
        
        %% GitOps Layer
        subgraph "GitOps Namespace"
            GITEA[📦 Gitea<br/>Port: 3000]
            ARGOCD[🔄 ArgoCD<br/>Port: 8080]
            GITEA_SVC[🔗 gitea Service]
            ARGOCD_SVC[🔗 argocd Service]
        end
        
        %% Database Layer
        subgraph "Database Namespace"
            CNPG[🐘 CloudNativePG Operator]
            POSTGRES[🗄️ PostgreSQL Cluster<br/>Port: 5432]
            DB_SVC[🔗 postgres Service]
        end
        
        %% Service Mesh
        subgraph "Linkerd Service Mesh"
            LINKERD[🔗 Linkerd Proxy]
            LINKERD_VIZ[📊 Linkerd Viz]
        end
        
        %% Local Registry
        subgraph "Container Registry"
            REGISTRY[📦 Docker Registry<br/>Port: 5000]
        end
    end

    %% Infrastructure Layer
    subgraph "Infrastructure (k3snode2)"
        WORKER[🖥️ K3s Worker Node]
    end

    %% External Services
    subgraph "Local Development"
        HOST[💻 Host Machine<br/>Terraform + Ansible]
    end

    %% GitOps Repositories
    subgraph "GitOps Repositories"
        APP_REPO[📁 app-source<br/>Rust Application Code]
        INFRA_REPO[📁 infrastructure<br/>K8s Manifests]
    end

    %% User Interactions
    USER --> BROWSER
    BROWSER --> INGRESS

    %% Ingress Routing
    INGRESS -->|keycloak.local| KC_SVC
    INGRESS -->|todolist-api.local| APP_SVC
    INGRESS -->|gitea.local| GITEA_SVC
    INGRESS -->|argocd.local| ARGOCD_SVC

    %% Service Connections
    KC_SVC --> KEYCLOAK
    APP_SVC --> APP
    GITEA_SVC --> GITEA
    ARGOCD_SVC --> ARGOCD
    DB_SVC --> POSTGRES

    %% Application Dependencies
    APP -->|JWT Validation| KEYCLOAK
    APP -->|Database Queries| DB_SVC
    CNPG --> POSTGRES

    %% Service Mesh Integration
    APP -.->|mTLS| LINKERD
    KEYCLOAK -.->|mTLS| LINKERD
    POSTGRES -.->|mTLS| LINKERD

    %% GitOps Flow
    HOST -->|Deploy| APP_REPO
    HOST -->|Deploy| INFRA_REPO
    GITEA -->|Host| APP_REPO
    GITEA -->|Host| INFRA_REPO
    ARGOCD -->|Sync| INFRA_REPO
    ARGOCD -->|Deploy| APP

    %% Container Registry
    HOST -->|Push Images| REGISTRY
    APP -->|Pull Image| REGISTRY
    KEYCLOAK -->|Pull Image| REGISTRY

    %% Infrastructure Management
    HOST -->|Terraform| WORKER
    HOST -->|Ansible| WORKER

    %% Styling
    classDef userClass fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef appClass fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef dbClass fill:#e8f5e8,stroke:#1b5e20,stroke-width:2px
    classDef authClass fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef gitopsClass fill:#e3f2fd,stroke:#0d47a1,stroke-width:2px
    classDef infraClass fill:#fce4ec,stroke:#880e4f,stroke-width:2px
    classDef meshClass fill:#f1f8e9,stroke:#33691e,stroke-width:2px

    class USER,BROWSER userClass
    class APP,APP_SVC appClass
    class POSTGRES,DB_SVC,CNPG dbClass
    class KEYCLOAK,KC_SVC authClass
    class GITEA,ARGOCD,GITEA_SVC,ARGOCD_SVC,APP_REPO,INFRA_REPO gitopsClass
    class HOST,WORKER,REGISTRY infraClass
    class LINKERD,LINKERD_VIZ meshClass
```

## Architecture Components

### 🏗️ Infrastructure Layer
- **Terraform**: Provisions Multipass VMs (k3snode1, k3snode2)
- **Ansible**: Configures K3s cluster with private registry support
- **K3s**: Lightweight Kubernetes distribution
- **Docker Registry**: Local container image storage

### 🔐 Identity & Access Management
- **Keycloak**: OIDC provider with custom realm
- **JWT Tokens**: Secure API authentication
- **RBAC**: Role-based access control

### 🦀 Application Layer
- **Rust API**: Actix Web framework with async/await
- **PostgreSQL**: CloudNativePG managed database
- **SQLx**: Async database driver with connection pooling

### 🔄 GitOps Pipeline
- **Gitea**: Self-hosted Git repository
- **ArgoCD**: Continuous deployment automation
- **Repository Structure**: Separate app-source and infrastructure repos

### 🔗 Service Mesh
- **Linkerd**: mTLS encryption and observability
- **Automatic Sidecar Injection**: Transparent service-to-service security
- **Traffic Metrics**: Request/response monitoring

### 🌐 Networking
- **Traefik Ingress**: Automatic SSL termination and routing
- **Local DNS**: /etc/hosts entries for service discovery
- **Service Discovery**: Kubernetes native service resolution