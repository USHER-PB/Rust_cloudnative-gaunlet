# CloudNativePG (CNPG) Service Guide

## 📊 Overview

CloudNativePG is a Kubernetes operator that manages PostgreSQL clusters with high availability, automated backups, and monitoring capabilities.

## 🚀 Deployment

### Quick Deploy
```bash
./scripts/services/deploy-cnpg.sh
```

### Manual Deploy
```bash
# Install CNPG operator
kubectl apply -f https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-1.20/releases/cnpg-1.20.0.yaml

# Create PostgreSQL cluster
kubectl apply -f - <<EOF
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: postgres
  namespace: todolist-api
spec:
  instances: 1
  postgresql:
    parameters:
      max_connections: "200"
      shared_buffers: "256MB"
      effective_cache_size: "1GB"
  bootstrap:
    initdb:
      database: todolist
      owner: todolist_user
      secret:
        name: postgres-credentials
  storage:
    size: 1Gi
    storageClass: local-path
EOF
```

## 🔧 Configuration

### Database Settings
- **Database**: `todolist`
- **User**: `todolist_user` 
- **Connection Host**: `postgres-rw.todolist-api.svc.cluster.local`
- **Port**: `5432`

### Storage
- **Storage Class**: `local-path`
- **Size**: `1Gi`
- **Persistent**: Yes

## 🌐 Access Information

### Connection Details
```bash
# Get connection secret
kubectl get secret postgres-app -n todolist-api -o yaml

# Connection string format
postgresql://todolist_user:password@postgres-rw.todolist-api.svc.cluster.local:5432/todolist
```

### Admin Access
```bash
# Connect to PostgreSQL cluster
kubectl exec -it postgres-1 -n todolist-api -- psql -U todolist_user -d todolist
```

## 📊 Monitoring

### Check Cluster Status
```bash
# Check cluster health
kubectl get cluster postgres -n todolist-api

# Check pods
kubectl get pods -n todolist-api -l cnpg.io/cluster=postgres

# View cluster details
kubectl describe cluster postgres -n todolist-api
```

### Logs
```bash
# View PostgreSQL logs
kubectl logs postgres-1 -n todolist-api

# View operator logs
kubectl logs deployment/cnpg-controller-manager -n cnpg-system
```

## 🔍 Troubleshooting

### Common Issues

#### Cluster Not Starting
```bash
# Check events
kubectl get events -n todolist-api --sort-by='.lastTimestamp'

# Check operator status
kubectl get pods -n cnpg-system

# Restart operator if needed
kubectl rollout restart deployment/cnpg-controller-manager -n cnpg-system
```

#### Connection Issues
```bash
# Test connection from within cluster
kubectl run -it --rm debug --image=postgres:15 --restart=Never -- psql -h postgres-rw.todolist-api.svc.cluster.local -U todolist_user -d todolist

# Check service endpoints
kubectl get endpoints postgres-rw -n todolist-api
```

#### Storage Issues
```bash
# Check PVC status
kubectl get pvc -n todolist-api

# Check storage class
kubectl get storageclass local-path
```

## 🔄 Backup & Recovery

### Manual Backup
```bash
# Create backup
kubectl apply -f - <<EOF
apiVersion: postgresql.cnpg.io/v1
kind: Backup
metadata:
  name: backup-$(date +%Y%m%d-%H%M%S)
  namespace: todolist-api
spec:
  cluster:
    name: postgres
EOF
```

### Restore from Backup
```bash
# List available backups
kubectl get backups -n todolist-api

# Restore cluster from backup
kubectl apply -f - <<EOF
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: postgres-restored
  namespace: todolist-api
spec:
  instances: 1
  bootstrap:
    recovery:
      backup:
        name: backup-20240101-120000
EOF
```

## 🔧 Maintenance

### Scaling
```bash
# Scale cluster (not recommended for single-node setups)
kubectl patch cluster postgres -n todolist-api --type='merge' -p='{"spec":{"instances":3}}'
```

### Updates
```bash
# Update PostgreSQL version (handled by operator)
kubectl patch cluster postgres -n todolist-api --type='merge' -p='{"spec":{"postgresql":{"image":"postgres:16"}}}'
```

### Resource Limits
```bash
# Update resource limits
kubectl patch cluster postgres -n todolist-api --type='merge' -p='{"spec":{"resources":{"requests":{"memory":"512Mi","cpu":"250m"},"limits":{"memory":"1Gi","cpu":"500m"}}}}'
```

## 📋 Health Checks

### Automated Checks
The CNPG operator provides built-in health checks:
- **Readiness**: PostgreSQL accepting connections
- **Liveness**: PostgreSQL process running
- **Startup**: Initial database setup complete

### Manual Health Check
```bash
# Check cluster status
kubectl get cluster postgres -n todolist-api -o jsonpath='{.status.phase}'

# Should return: "Cluster in healthy state"
```

## 🔗 Integration

### Application Connection
Applications should use the read-write service:
```yaml
env:
- name: DATABASE_URL
  value: "postgresql://todolist_user:password@postgres-rw.todolist-api.svc.cluster.local:5432/todolist"
```

### Secret Management
```bash
# Application secret is automatically created
kubectl get secret postgres-app -n todolist-api

# Contains:
# - username: base64 encoded username
# - password: base64 encoded password
# - dbname: base64 encoded database name
# - host: base64 encoded hostname
# - port: base64 encoded port
```

## 📚 Additional Resources

- [CloudNativePG Documentation](https://cloudnative-pg.io/documentation/)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Kubernetes Operator Pattern](https://kubernetes.io/docs/concepts/extend-kubernetes/operator/)
