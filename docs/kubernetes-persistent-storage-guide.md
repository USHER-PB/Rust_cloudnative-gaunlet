# 📚 Kubernetes Persistent Storage Guide: Never Lose Data Again!

## 🚨 **The Problem: Why Your Gitea Data Disappeared**

### **What Happened:**
Your Gitea repositories kept disappearing because they were stored in **ephemeral container storage** - storage that vanishes when pods restart or nodes run out of space.

### **Real-World Analogy:**
Think of it like this:
- **Ephemeral Storage** = Writing notes on a whiteboard that gets erased every time someone leaves the room
- **Persistent Storage** = Writing in a permanent notebook that stays even if you change rooms

## 🏗️ **Kubernetes Storage Architecture**

### **Storage Types in Kubernetes:**

```
┌─────────────────────────────────────────────────────────────┐
│                    KUBERNETES STORAGE                       │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  📁 EPHEMERAL (Temporary)     📁 PERSISTENT (Permanent)     │
│  ├─ Container filesystem      ├─ PersistentVolume (PV)      │
│  ├─ EmptyDir volumes          ├─ PersistentVolumeClaim (PVC) │
│  ├─ ConfigMaps/Secrets        ├─ StorageClass               │
│  └─ ❌ LOST on pod restart    └─ ✅ SURVIVES restarts       │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## 🔧 **The Solution: Persistent Volumes Explained**

### **Three Key Components:**

#### 1️⃣ **PersistentVolume (PV)** - The Actual Storage
```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: gitea-pv
spec:
  capacity:
    storage: 10Gi              # Size of storage
  accessModes:
    - ReadWriteOnce            # How it can be accessed
  hostPath:
    path: /var/lib/gitea-data  # Real path on VM
```

**Think of PV as:** A physical hard drive or storage device

#### 2️⃣ **PersistentVolumeClaim (PVC)** - The Storage Request
```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: gitea-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi            # How much storage to request
```

**Think of PVC as:** A reservation or ticket to use the storage

#### 3️⃣ **Volume Mount in Pod** - Connecting Storage to Application
```yaml
spec:
  containers:
  - name: gitea
    volumeMounts:
    - name: gitea-storage
      mountPath: /data         # Where app sees the storage
  volumes:
  - name: gitea-storage
    persistentVolumeClaim:
      claimName: gitea-pvc     # Which PVC to use
```

**Think of Volume Mount as:** Plugging the hard drive into your computer

## 🔄 **Before vs After Comparison**

### **❌ BEFORE (Broken - Ephemeral Storage):**
```yaml
# What you had - NO persistence
spec:
  containers:
  - name: gitea
    image: gitea:1.22.0
    # ❌ No volumeMounts
    # ❌ No volumes
    # ❌ Data stored in container filesystem
    # ❌ LOST when pod restarts!
```

**Result:** 
- ❌ Repositories disappear on pod restart
- ❌ User sessions lost
- ❌ Configuration reset
- ❌ Data lost during node pressure

### **✅ AFTER (Fixed - Persistent Storage):**
```yaml
# What you'll have - FULL persistence
spec:
  containers:
  - name: gitea
    image: gitea:1.22.0
    volumeMounts:
    - name: gitea-storage
      mountPath: /data        # ✅ Persistent mount point
  volumes:
  - name: gitea-storage
    persistentVolumeClaim:
      claimName: gitea-pvc    # ✅ Claims persistent storage
```

**Result:**
- ✅ Repositories persist forever
- ✅ User sessions maintained
- ✅ Configuration preserved
- ✅ Data survives node issues

## 🛠️ **Step-by-Step Migration Process**

### **Phase 1: Backup (Safety First)**
```bash
# Backup existing data
kubectl exec -n gitea deployment/gitea -- tar czf /tmp/backup.tar.gz /data
```

### **Phase 2: Create Storage Infrastructure**
```bash
# Create directory on VM node
multipass exec k3snode1 -- sudo mkdir -p /var/lib/gitea-data
multipass exec k3snode1 -- sudo chown 1000:1000 /var/lib/gitea-data
```

### **Phase 3: Deploy Persistent Resources**
```bash
# Apply new persistent deployment
kubectl apply -f kubernetes/gitea/gitea-persistent-deployment.yml
```

### **Phase 4: Verify and Test**
```bash
# Test persistence
kubectl exec -n gitea deployment/gitea -- echo "test" > /data/test.txt
kubectl delete pod -l app=gitea -n gitea  # Force restart
kubectl exec -n gitea deployment/gitea -- cat /data/test.txt  # Should still exist!
```

## 📊 **Storage Access Modes Explained**

| Access Mode | Description | Use Case |
|-------------|-------------|----------|
| `ReadWriteOnce` (RWO) | Single node read-write | Databases, single-instance apps |
| `ReadOnlyMany` (ROX) | Multiple nodes read-only | Static content, shared configs |
| `ReadWriteMany` (RWX) | Multiple nodes read-write | Shared file systems |

**For Gitea:** Use `ReadWriteOnce` since only one Gitea instance needs write access.

## 🔍 **Troubleshooting Common Issues**

### **Issue 1: PVC Stuck in Pending**
```bash
# Check PVC status
kubectl describe pvc gitea-pvc -n gitea

# Common causes:
# - No available PV matching the PVC requirements
# - StorageClass not found
# - Insufficient storage capacity
```

### **Issue 2: Pod Can't Mount Volume**
```bash
# Check pod events
kubectl describe pod -l app=gitea -n gitea

# Common causes:
# - PVC not bound
# - Directory permissions on host
# - Node selector issues
```

### **Issue 3: Data Not Persisting**
```bash
# Verify mount inside container
kubectl exec -n gitea deployment/gitea -- df -h /data
kubectl exec -n gitea deployment/gitea -- mount | grep /data

# Should show persistent mount, not tmpfs
```

## 🚀 **Best Practices for Production**

### **1. Storage Sizing**
```yaml
# Plan for growth
spec:
  resources:
    requests:
      storage: 50Gi  # Start with enough space for growth
```

### **2. Backup Strategy**
```bash
# Regular backups of the host path
sudo tar czf /backup/gitea-$(date +%Y%m%d).tar.gz /var/lib/gitea-data
```

### **3. Monitoring Storage Usage**
```bash
# Monitor storage usage
kubectl exec -n gitea deployment/gitea -- df -h /data
```

### **4. Resource Limits**
```yaml
# Prevent storage exhaustion
spec:
  containers:
  - name: gitea
    resources:
      limits:
        ephemeral-storage: "2Gi"  # Limit temp storage usage
```

## 🎯 **Why This Fixes Your Problem**

### **Root Cause Analysis:**
1. **Node Resource Pressure** → Kubernetes evicts pods to free space
2. **Pod Restart** → Container filesystem is recreated (empty)
3. **No Persistent Storage** → All data lost
4. **User Experience** → Repositories disappear, login sessions lost

### **How Persistent Volumes Solve This:**
1. **Data Lives Outside Pod** → Stored on VM filesystem at `/var/lib/gitea-data`
2. **Pod Restarts Don't Affect Data** → Storage is remounted to new pod
3. **Node Pressure Handled** → Data persists even if pod is evicted
4. **Consistent Experience** → Repositories and sessions persist

## 📝 **Quick Reference Commands**

### **Check Storage Status:**
```bash
kubectl get pv,pvc -n gitea
kubectl describe pvc gitea-pvc -n gitea
```

### **Monitor Storage Usage:**
```bash
kubectl exec -n gitea deployment/gitea -- df -h /data
```

### **Test Persistence:**
```bash
# Create test file
kubectl exec -n gitea deployment/gitea -- touch /data/persistence-test

# Restart pod
kubectl delete pod -l app=gitea -n gitea

# Check if file exists after restart
kubectl exec -n gitea deployment/gitea -- ls -la /data/persistence-test
```

### **Backup Data:**
```bash
# From inside cluster
kubectl exec -n gitea deployment/gitea -- tar czf /tmp/backup.tar.gz /data

# From host node
multipass exec k3snode1 -- sudo tar czf /tmp/gitea-backup.tar.gz /var/lib/gitea-data
```

## 🏆 **Success Indicators**

After implementing persistent storage, you should see:

✅ **Repositories persist** across pod restarts  
✅ **User sessions maintained** when accessing Gitea  
✅ **Configuration preserved** (settings, users, etc.)  
✅ **Data survives** node resource pressure  
✅ **Consistent performance** without data loss  

## 🚨 **Never Forget: The Golden Rule**

> **"If your application stores important data, ALWAYS use persistent volumes in Kubernetes!"**

### **Applications That MUST Have Persistent Storage:**
- 🗄️ **Databases** (PostgreSQL, MySQL, MongoDB)
- 📁 **File Storage** (Gitea, Nextcloud, MinIO)
- 📊 **Monitoring** (Prometheus, Grafana)
- 🔐 **Identity Systems** (Keycloak with file-based storage)
- 📝 **Content Management** (WordPress, Ghost)

---

*Remember: Ephemeral storage is like writing in sand - it disappears with the tide. Persistent storage is like carving in stone - it lasts forever!* 🏛️
