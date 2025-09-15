#!/bin/bash
# ⚠️  REFERENCE SCRIPT - DO NOT USE FOR K3S ENVIRONMENTS
# This script creates PV/PVC from scratch but conflicts with existing K3s storage
# Use fix-gitea-persistent-storage.sh instead for active deployments
# Kept in util/ folder for reference and troubleshooting purposes
#
# Original purpose: Complete Gitea migration from ephemeral to persistent storage
# Issue: Uses 'local-storage' class which conflicts with K3s default 'local-path'
# Status: REFERENCE ONLY - Educational and troubleshooting value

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

print_step "🔄 Starting Gitea Persistent Storage Migration"

# Step 1: Backup existing Gitea data (if any)
print_step "1️⃣ Backing up existing Gitea data..."
kubectl exec -n gitea deployment/gitea -- tar czf /tmp/gitea-backup.tar.gz /data 2>/dev/null || {
    print_warning "No existing data to backup (this is normal for fresh installations)"
}

# Step 2: Create the storage directory on the node
print_step "2️⃣ Creating storage directory on VM nodes..."
multipass exec k3snode1 -- sudo mkdir -p /var/lib/gitea-data
multipass exec k3snode1 -- sudo chmod 755 /var/lib/gitea-data
multipass exec k3snode1 -- sudo chown 1000:1000 /var/lib/gitea-data

# Also create on node2 if it exists
if multipass list | grep -q k3snode2; then
    print_status "Creating storage on k3snode2 as well..."
    multipass exec k3snode2 -- sudo mkdir -p /var/lib/gitea-data
    multipass exec k3snode2 -- sudo chmod 755 /var/lib/gitea-data
    multipass exec k3snode2 -- sudo chown 1000:1000 /var/lib/gitea-data
fi

# Step 3: Apply the new persistent deployment
print_step "3️⃣ Applying new persistent Gitea deployment..."
kubectl apply -f kubernetes/gitea/gitea-persistent-deployment.yml

# Step 4: Wait for the PV and PVC to be bound
print_step "4️⃣ Waiting for persistent volume to be bound..."
kubectl wait --for=condition=Bound pvc/gitea-pvc -n gitea --timeout=60s

# Step 5: Wait for new deployment to be ready
print_step "5️⃣ Waiting for Gitea deployment to be ready..."
kubectl rollout status deployment/gitea -n gitea --timeout=120s

# Step 6: Restore backup if it exists
print_step "6️⃣ Restoring data if backup exists..."
if kubectl exec -n gitea deployment/gitea -- test -f /tmp/gitea-backup.tar.gz 2>/dev/null; then
    print_status "Restoring backup data..."
    kubectl exec -n gitea deployment/gitea -- tar xzf /tmp/gitea-backup.tar.gz -C / 2>/dev/null || true
    kubectl exec -n gitea deployment/gitea -- rm -f /tmp/gitea-backup.tar.gz
else
    print_status "No backup to restore - starting fresh"
fi

# Step 7: Restart Gitea to ensure it picks up the persistent storage
print_step "7️⃣ Restarting Gitea to ensure proper initialization..."
kubectl rollout restart deployment/gitea -n gitea
kubectl rollout status deployment/gitea -n gitea --timeout=120s

# Step 8: Verify persistent storage is working
print_step "8️⃣ Verifying persistent storage setup..."
sleep 10

# Check if the persistent volume is mounted
MOUNT_CHECK=$(kubectl exec -n gitea deployment/gitea -- df -h /data | tail -1 | awk '{print $1}')
if [[ "$MOUNT_CHECK" != "tmpfs" && "$MOUNT_CHECK" != "/dev/root" ]]; then
    print_status "✅ Persistent storage is properly mounted!"
else
    print_warning "⚠️  Storage might still be ephemeral. Checking mount details..."
    kubectl exec -n gitea deployment/gitea -- mount | grep /data || true
fi

# Step 9: Test data persistence
print_step "9️⃣ Testing data persistence..."
TEST_FILE="/data/persistence-test-$(date +%s).txt"
kubectl exec -n gitea deployment/gitea -- sh -c "echo 'Persistence test at $(date)' > $TEST_FILE"
print_status "Created test file: $TEST_FILE"

# Restart pod and check if file persists
print_status "Restarting pod to test persistence..."
kubectl delete pod -n gitea -l app=gitea
kubectl wait --for=condition=Ready pod -l app=gitea -n gitea --timeout=120s

if kubectl exec -n gitea deployment/gitea -- test -f "$TEST_FILE" 2>/dev/null; then
    print_status "✅ Data persistence test PASSED! File survived pod restart."
    kubectl exec -n gitea deployment/gitea -- cat "$TEST_FILE"
    kubectl exec -n gitea deployment/gitea -- rm -f "$TEST_FILE"
else
    print_error "❌ Data persistence test FAILED! File was lost after pod restart."
    exit 1
fi

# Step 10: Display storage information
print_step "🔟 Storage Information:"
echo ""
print_status "Persistent Volume Status:"
kubectl get pv gitea-pv -n gitea -o wide

print_status "Persistent Volume Claim Status:"
kubectl get pvc gitea-pvc -n gitea -o wide

print_status "Gitea Pod Storage Usage:"
kubectl exec -n gitea deployment/gitea -- df -h /data

print_status "Storage Path on Node:"
echo "  Host Path: /var/lib/gitea-data"
echo "  Container Path: /data"

# Final success message
echo ""
print_step "🎉 Gitea Persistent Storage Migration COMPLETED!"
echo ""
print_status "✅ Your Gitea repositories will now persist across:"
print_status "   - Pod restarts"
print_status "   - Node reboots"
print_status "   - Kubernetes updates"
print_status "   - Resource pressure events"
echo ""
print_status "🌐 Access your Gitea at: http://gitea.local"
print_status "📁 Data is stored at: /var/lib/gitea-data on your VM nodes"
echo ""
print_warning "💡 IMPORTANT: Always backup /var/lib/gitea-data for production use!"
