# Day 11: Enter the Mesh - Implementation Plan

## 🎯 Cloud-Native Gauntlet Day 11 Requirements

According to the challenge:
- **Install Linkerd**: Deploy + check
- **Namespace injection**: Annotate for sidecars  
- **Redeploy app**: Ensure injection
- **Observability**: Use linkerd viz
- **mTLS**: Confirm encrypted traffic

## 📋 Implementation Steps

### Phase 1: Linkerd Installation (15 minutes)
1. **Pre-flight checks**: Verify cluster readiness
2. **Install Linkerd CLI**: Download and install linkerd CLI
3. **Install control plane**: Deploy Linkerd control plane
4. **Verify installation**: Check all components are running

### Phase 2: Service Mesh Configuration (10 minutes)
1. **Namespace injection**: Annotate application namespaces
2. **Redeploy applications**: Restart deployments to inject sidecars
3. **Verify injection**: Confirm sidecars are running

### Phase 3: Observability Setup (10 minutes)
1. **Install Linkerd Viz**: Deploy observability extension
2. **Configure dashboard**: Set up web access
3. **Verify metrics**: Check traffic and mTLS status

### Phase 4: Testing and Validation (10 minutes)
1. **mTLS verification**: Confirm encrypted communication
2. **Traffic analysis**: Verify service-to-service communication
3. **Dashboard access**: Test observability features
4. **End-to-end testing**: Complete system validation

## 🛠️ Technical Implementation

### Services to Mesh
- **todolist-api**: Main Rust application
- **keycloak**: Identity provider
- **gitea**: Git server
- **argocd**: GitOps controller
- **postgresql**: Database (via CNPG)

### Expected Outcomes
- All services communicate via mTLS
- Traffic metrics visible in Linkerd dashboard
- Automatic sidecar injection working
- Zero-downtime deployment achieved
- Service mesh observability functional

## 🧪 Success Criteria
- [ ] Linkerd control plane healthy
- [ ] All application pods have sidecars
- [ ] mTLS enabled between services
- [ ] Linkerd dashboard accessible
- [ ] Traffic metrics showing encrypted communication
- [ ] All existing functionality preserved

## 📊 Verification Commands
```bash
# Check Linkerd status
linkerd check

# Verify mTLS
linkerd viz edges

# Check injected pods
kubectl get pods -o wide --all-namespaces

# Access dashboard
linkerd viz dashboard
```

This implementation follows the Cloud-Native Gauntlet Day 11 requirements exactly as specified.
