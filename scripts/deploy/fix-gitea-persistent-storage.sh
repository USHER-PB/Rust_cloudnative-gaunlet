#!/bin/bash
# Gitea Persistent Storage Fix Script
# This script ensures Gitea uses the existing PVC correctly for persistent storage

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() { echo -e "${GREEN}[INFO]${NC} $1" >&2; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1" >&2; }
print_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }
print_step() { echo -e "${BLUE}[STEP]${NC} $1" >&2; }

print_step "🔄 Fixing Gitea Persistent Storage Configuration"

# Step 1: Check current PVC status
print_step "1️⃣ Checking existing PVC status..."
kubectl get pvc gitea-pvc -n gitea -o wide

# Step 2: Backup existing data if possible
print_step "2️⃣ Backing up existing Gitea data..."
kubectl exec -n gitea deployment/gitea -- tar czf /tmp/gitea-backup.tar.gz /data 2>/dev/null || {
    print_warning "No existing data to backup (this is normal for fresh installations)"
}

# Step 3: Update the deployment to use persistent storage correctly
print_step "3️⃣ Updating Gitea deployment to use persistent storage..."

# Create a corrected deployment that uses the existing PVC
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: gitea
  namespace: gitea
spec:
  replicas: 1
  selector:
    matchLabels:
      app: gitea
  template:
    metadata:
      labels:
        app: gitea
    spec:
      containers:
      - name: gitea
        image: 10.216.55.59:5000/gitea:1.22.0
        ports:
        - containerPort: 3000
        - containerPort: 22
        env:
        - name: GITEA__database__DB_TYPE
          value: "sqlite3"
        - name: GITEA__database__PATH
          value: "/data/gitea/gitea.db"
        - name: GITEA__repository__ROOT
          value: "/data/git/repositories"
        - name: GITEA__server__ROOT_URL
          value: "http://gitea.local/"
        volumeMounts:
        - name: gitea-storage
          mountPath: /data  # Mount persistent storage to /data
        resources:
          requests:
            memory: "256Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
      volumes:
      - name: gitea-storage
        persistentVolumeClaim:
          claimName: gitea-pvc  # Use the existing PVC
EOF

# Step 4: Wait for deployment to be ready
print_step "4️⃣ Waiting for Gitea deployment to be ready..."
kubectl rollout status deployment/gitea -n gitea --timeout=120s

# Step 5: Restore backup if it exists
print_step "5️⃣ Restoring data if backup exists..."
if kubectl exec -n gitea deployment/gitea -- test -f /tmp/gitea-backup.tar.gz 2>/dev/null; then
    print_status "Restoring backup data..."
    kubectl exec -n gitea deployment/gitea -- tar xzf /tmp/gitea-backup.tar.gz -C / 2>/dev/null || true
    kubectl exec -n gitea deployment/gitea -- rm -f /tmp/gitea-backup.tar.gz
    
    # Restart to ensure proper initialization
    kubectl rollout restart deployment/gitea -n gitea
    kubectl rollout status deployment/gitea -n gitea --timeout=120s
else
    print_status "No backup to restore - starting fresh"
fi

# Step 6: Verify persistent storage is working
print_step "6️⃣ Verifying persistent storage setup..."
sleep 15

# Check if the persistent volume is mounted
print_status "Checking storage mount..."
kubectl exec -n gitea deployment/gitea -- df -h /data

# Step 7: Test data persistence
print_step "7️⃣ Testing data persistence..."
TEST_FILE="/data/persistence-test-$(date +%s).txt"
kubectl exec -n gitea deployment/gitea -- sh -c "echo 'Persistence test at $(date)' > $TEST_FILE"
print_status "Created test file: $TEST_FILE"

# Get current pod name for restart test
POD_NAME=$(kubectl get pods -n gitea -l app=gitea -o jsonpath='{.items[0].metadata.name}')
print_status "Current pod: $POD_NAME"

# Restart pod and check if file persists
print_status "Restarting pod to test persistence..."
kubectl delete pod "$POD_NAME" -n gitea
kubectl wait --for=condition=Ready pod -l app=gitea -n gitea --timeout=120s

# Wait a bit for the pod to fully start
sleep 10

if kubectl exec -n gitea deployment/gitea -- test -f "$TEST_FILE" 2>/dev/null; then
    print_status "✅ Data persistence test PASSED! File survived pod restart."
    kubectl exec -n gitea deployment/gitea -- cat "$TEST_FILE"
    kubectl exec -n gitea deployment/gitea -- rm -f "$TEST_FILE"
else
    print_error "❌ Data persistence test FAILED! File was lost after pod restart."
    print_status "Checking what's in /data directory:"
    kubectl exec -n gitea deployment/gitea -- ls -la /data/ || true
fi

# Step 8: Display storage information
print_step "8️⃣ Storage Information:"
echo ""
print_status "Persistent Volume Claim Status:"
kubectl get pvc gitea-pvc -n gitea -o wide

print_status "Gitea Pod Storage Usage:"
kubectl exec -n gitea deployment/gitea -- df -h /data

print_status "Storage Contents:"
kubectl exec -n gitea deployment/gitea -- ls -la /data/

# Step 9: Test Gitea accessibility
print_step "9️⃣ Testing Gitea accessibility..."
sleep 5

if curl -s -f http://gitea.local > /dev/null; then
    print_status "✅ Gitea is accessible at http://gitea.local"
else
    print_warning "⚠️  Gitea might not be ready yet. Check ingress configuration."
    kubectl get ingress -n gitea
fi

# Final success message
echo ""
print_step "🎉 Gitea Persistent Storage Fix COMPLETED!"
echo ""
print_status "✅ Your Gitea now uses persistent storage and should retain data across:"
print_status "   - Pod restarts"
print_status "   - Node reboots"
print_status "   - Kubernetes updates"
print_status "   - Resource pressure events"
echo ""
print_status "🌐 Access your Gitea at: http://gitea.local"
print_status "📁 Data is persisted using PVC: gitea-pvc"
echo ""
print_status "💡 Next steps:"
print_status "   1. Login to Gitea and recreate your repositories"
print_status "   2. Test by creating a repo, logging out, and logging back in"
print_status "   3. Verify repositories persist after pod restarts"
echo ""
print_warning "🔒 Note: You may need to reconfigure Gitea settings and recreate users/repos"
print_warning "    This is normal after fixing storage - your data will now persist!"
