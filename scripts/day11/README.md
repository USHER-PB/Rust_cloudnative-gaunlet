# Day 11: Enter the Mesh - Scripts

This directory contains all scripts for implementing Day 11 of the Cloud-Native Gauntlet: service mesh with Linkerd.

## 🚀 Quick Start

```bash
# Complete automated deployment
./deploy-day11.sh

# Or run step by step
./install-linkerd.sh
./inject-services.sh  
./verify-mesh.sh
```

## 📁 Scripts Overview

### `deploy-day11.sh`
**Complete orchestrated deployment**
- Runs all phases in correct order
- Includes error handling and verification
- Sets up dashboard access
- **Use this for automated deployment**

### `install-linkerd.sh`
**Phase 1: Linkerd Installation**
- Downloads and installs Linkerd CLI
- Deploys control plane and viz extension
- Runs pre-flight and post-install checks
- Verifies installation health

### `inject-services.sh`
**Phase 2: Service Mesh Injection**
- Annotates namespaces for automatic injection
- Restarts deployments to inject sidecars
- Verifies sidecar injection success
- Checks initial mTLS status

### `verify-mesh.sh`
**Phase 3: Comprehensive Verification**
- Tests control plane health
- Verifies sidecar injection
- Checks mTLS encryption
- Tests application functionality
- Validates observability features

## 🎯 Expected Results

After successful deployment:
- All services communicate via mTLS
- Linkerd dashboard accessible at http://linkerd.local
- Service mesh metrics and observability functional
- Zero impact on existing application functionality

## 🔧 Troubleshooting

If deployment fails:
1. Check cluster connectivity: `kubectl cluster-info`
2. Verify Linkerd health: `linkerd check`
3. Check pod status: `kubectl get pods --all-namespaces`
4. Re-run verification: `./verify-mesh.sh`

## 📊 Verification Commands

```bash
# Check overall health
linkerd check && linkerd viz check

# View meshed services
linkerd viz stat deployments --all-namespaces

# Monitor live traffic
linkerd viz top deployments

# Check mTLS status
linkerd viz edges
```

## 🏆 Success Criteria

Day 11 is complete when:
- [ ] `linkerd check` passes
- [ ] All pods show 2/2 READY (sidecar injected)
- [ ] `linkerd viz edges` shows secured connections
- [ ] Dashboard accessible at http://linkerd.local
- [ ] All applications remain functional
