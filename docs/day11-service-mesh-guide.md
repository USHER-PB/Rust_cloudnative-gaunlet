# Day 11: Enter the Mesh - Service Mesh Implementation Guide

## 🎯 Cloud-Native Gauntlet Day 11 Objectives

**Requirements from the challenge:**
- Install Linkerd: Deploy + check ✅
- Namespace injection: Annotate for sidecars ✅  
- Redeploy app: Ensure injection ✅
- Observability: Use linkerd viz ✅
- mTLS: Confirm encrypted traffic ✅

## 🚀 Quick Start

### Option 1: Complete Automated Deployment
```bash
cd scripts/day11
./deploy-day11.sh
```

### Option 2: Step-by-Step Manual Deployment
```bash
# Step 1: Install Linkerd
./install-linkerd.sh

# Step 2: Inject services into mesh
./inject-services.sh

# Step 3: Verify everything works
./verify-mesh.sh
```

## 📋 What Gets Deployed

### Service Mesh Components
- **Linkerd Control Plane**: Core service mesh infrastructure
- **Linkerd Viz**: Observability and metrics dashboard
- **Automatic Injection**: Sidecar proxies for all services

### Meshed Services
- **todolist-api**: Main Rust application
- **keycloak**: Identity and access management
- **gitea**: Git server for GitOps
- **argocd**: GitOps continuous deployment
- **postgresql**: Database (via CNPG operator)

## 🔒 Security Features

### mTLS (Mutual TLS)
- **Automatic**: All service-to-service communication encrypted
- **Zero Configuration**: Linkerd handles certificate management
- **Verification**: Check status via `linkerd viz edges`

### Network Policies
- **Sidecar Injection**: Automatic proxy injection for new pods
- **Traffic Interception**: All traffic routed through Linkerd proxies
- **Identity**: Each service gets a unique cryptographic identity

## 📊 Observability Features

### Linkerd Dashboard
- **Access**: http://linkerd.local (after deployment)
- **Real-time Metrics**: Request rates, latencies, success rates
- **Service Map**: Visual representation of service communication
- **mTLS Status**: See which connections are encrypted

### CLI Tools
```bash
# Check overall health
linkerd check

# View service statistics  
linkerd viz stat deployments --all-namespaces

# Monitor live traffic
linkerd viz top deployments

# See service communication edges
linkerd viz edges

# Open web dashboard
linkerd viz dashboard
```

## 🧪 Testing and Verification

### Automated Testing
```bash
# Run comprehensive mesh verification
./verify-mesh.sh
```

### Manual Verification
```bash
# 1. Check control plane health
linkerd check

# 2. Verify sidecar injection
kubectl get pods -o wide --all-namespaces
# Look for 2/2 READY (main container + linkerd-proxy)

# 3. Check mTLS status
linkerd viz edges
# Should show "secured" connections

# 4. Test application functionality
curl http://todolist-api.local/api/health
curl http://keycloak.local
curl http://gitea.local
curl http://argocd.local
```

## 🔧 Troubleshooting

### Common Issues

#### Pods Not Getting Sidecars
```bash
# Check namespace annotation
kubectl get namespace todolist-api -o yaml | grep inject

# Re-annotate if needed
kubectl annotate namespace todolist-api linkerd.io/inject=enabled --overwrite

# Restart deployment
kubectl rollout restart deployment/todolist-api-deployment -n todolist-api
```

#### Control Plane Issues
```bash
# Check control plane status
linkerd check

# View control plane logs
kubectl logs -n linkerd -l linkerd.io/control-plane-component=controller

# Reinstall if needed
linkerd install | kubectl apply -f -
```

#### Dashboard Not Accessible
```bash
# Check viz extension
linkerd viz check

# Verify ingress
kubectl get ingress -n linkerd-viz

# Check /etc/hosts entry
grep linkerd.local /etc/hosts
```

## 📈 Performance Impact

### Resource Usage
- **CPU Overhead**: ~5-10% per service
- **Memory Overhead**: ~20-50MB per sidecar
- **Latency**: <1ms additional latency
- **Network**: Minimal impact on throughput

### Benefits
- **Security**: Automatic mTLS encryption
- **Observability**: Detailed metrics and tracing
- **Reliability**: Automatic retries and load balancing
- **Debugging**: Traffic inspection and monitoring

## 🎓 Learning Outcomes

After completing Day 11, you will have:

### Technical Skills
- ✅ **Service Mesh Architecture**: Understanding of sidecar proxy pattern
- ✅ **mTLS Implementation**: Automatic service-to-service encryption
- ✅ **Observability**: Traffic monitoring and metrics collection
- ✅ **Zero-Trust Networking**: Identity-based service communication

### Practical Experience
- ✅ **Linkerd Installation**: Control plane and data plane deployment
- ✅ **Sidecar Injection**: Automatic and manual proxy injection
- ✅ **Traffic Management**: Service discovery and load balancing
- ✅ **Debugging**: Using observability tools for troubleshooting

## 🌐 Service Mesh Architecture

```mermaid
graph TB
    subgraph "Linkerd Control Plane"
        CP[Controller]
        ID[Identity]
        DEST[Destination]
    end
    
    subgraph "todolist-api namespace"
        API[todolist-api]
        API_PROXY[linkerd-proxy]
        API --> API_PROXY
    end
    
    subgraph "keycloak namespace"
        KC[keycloak]
        KC_PROXY[linkerd-proxy]
        KC --> KC_PROXY
    end
    
    subgraph "gitea namespace"
        GT[gitea]
        GT_PROXY[linkerd-proxy]
        GT --> GT_PROXY
    end
    
    API_PROXY -.->|mTLS| KC_PROXY
    API_PROXY -.->|mTLS| GT_PROXY
    KC_PROXY -.->|mTLS| GT_PROXY
    
    CP --> API_PROXY
    CP --> KC_PROXY
    CP --> GT_PROXY
    
    subgraph "Observability"
        VIZ[Linkerd Viz]
        DASH[Dashboard]
        VIZ --> DASH
    end
```

## 🏆 Success Criteria

Your Day 11 implementation is successful when:

- [ ] **Linkerd control plane is healthy**: `linkerd check` passes
- [ ] **All services have sidecars**: Pods show 2/2 READY status
- [ ] **mTLS is enabled**: `linkerd viz edges` shows secured connections
- [ ] **Dashboard is accessible**: http://linkerd.local works
- [ ] **Applications function normally**: All existing functionality preserved
- [ ] **Observability works**: Traffic metrics visible in dashboard

## 🎉 Completion

Congratulations! You have successfully completed Day 11 of the Cloud-Native Gauntlet. Your services are now:

- **Secured** with automatic mTLS encryption
- **Observable** through comprehensive metrics and dashboard
- **Resilient** with automatic retries and load balancing
- **Identity-aware** with cryptographic service identity

Your Cloud-Native Gauntlet journey is nearly complete - only the final documentation (Day 12) remains!
