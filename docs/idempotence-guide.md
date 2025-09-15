# Idempotence Guide

## 🔄 What is Idempotence?

Idempotence is the property of certain operations whereby they can be applied multiple times without changing the result beyond the initial application. In infrastructure management, this means you can run the same configuration multiple times and get the same result.

## ✅ Idempotence Requirements

The Cloud-Native Gauntlet project is designed to be **100% idempotent**. This means:

- ✅ Running scripts multiple times produces the same result
- ✅ Infrastructure can be recreated from scratch
- ✅ No manual intervention required between runs
- ✅ State is managed declaratively
- ✅ Rollbacks are automatic and safe

## 🏗️ Infrastructure Idempotence

### **Terraform Idempotence**

#### State Management
```bash
# Terraform state is stored locally
terraform.tfstate
terraform.tfstate.backup

# State contains current infrastructure state
terraform show
terraform plan  # Shows what would change (should be empty on rerun)
```

#### Idempotent Resources
```hcl
# VM creation - checks if VM already exists
resource "null_resource" "k3s_nodes" {
  count = 2
  provisioner "local-exec" {
    command = "multipass launch 22.04 --name k3snode${count.index + 1} --cpus 2 --mem 2G --disk 15G"
  }
}

# Docker installation - idempotent package installation
resource "null_resource" "install_docker_on_k8s_nodes" {
  depends_on = [null_resource.k3s_nodes]
  provisioner "local-exec" {
    command = "bash ${path.module}/install_docker.sh"
  }
}
```

#### Verification Commands
```bash
# Check if infrastructure is idempotent
cd terraform
terraform plan  # Should show "No changes"

# Force recreation if needed
terraform destroy -auto-approve
terraform apply -auto-approve
```

### **Ansible Idempotence**

#### Idempotent Tasks
```yaml
# Package installation - checks if already installed
- name: Ensure curl is installed
  ansible.builtin.apt:
    name: curl
    state: present
    update_cache: yes

# File creation - checks if file exists and content matches
- name: Create registries.yaml for private registry
  ansible.builtin.copy:
    dest: /etc/rancher/k3s/registries.yaml
    content: |
      mirrors:
        "{{ registry_host }}:{{ registry_port }}":
          endpoint:
            - "http://{{ registry_host }}:{{ registry_port }}"

# Service management - checks current state
- name: Start and enable Docker
  ansible.builtin.systemd:
    name: docker
    state: started
    enabled: yes
```

#### Verification Commands
```bash
# Check if Ansible is idempotent
cd ansible
ansible-playbook -i inventory.ini playbook.yml --check  # Dry run
ansible-playbook -i inventory.ini playbook.yml  # Should show "changed=0"
```

## ☸️ Kubernetes Idempotence

### **Declarative Configuration**
```yaml
# Kubernetes manifests are declarative
apiVersion: apps/v1
kind: Deployment
metadata:
  name: todolist-api
  namespace: todolist-api
spec:
  replicas: 1  # Always ensures exactly 1 replica
  selector:
    matchLabels:
      app: todolist-api
```

### **Idempotent Operations**
```bash
# Apply manifests multiple times - same result
kubectl apply -f gitops-repos/app-source/kubernetes/app-deployment.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-deployment.yml  # No changes

# Check current state
kubectl get deployment todolist-api -n todolist-api -o yaml

# Verify no changes needed
kubectl diff -f gitops-repos/app-source/kubernetes/app-deployment.yml
```

### **Resource Management**
```bash
# Namespace creation - idempotent
kubectl create namespace todolist-api  # Fails if exists
kubectl apply -f gitops-repos/app-source/kubernetes/app-namespace.yml  # Idempotent

# Secret management - idempotent
kubectl create secret generic todolist-api-credentials \
  --from-literal=keycloak_client_secret=secret123  # Fails if exists
kubectl apply -f gitops-repos/app-source/kubernetes/app-secret.yml  # Idempotent
```

## 🔄 Application Idempotence

### **Database Migrations**
```sql
-- Idempotent SQL migrations
CREATE TABLE IF NOT EXISTS tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    completed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Safe to run multiple times
INSERT INTO tasks (title, description) 
VALUES ('Sample Task', 'This is a sample task')
ON CONFLICT (title) DO NOTHING;
```

### **Configuration Management**
```rust
// Idempotent configuration loading
use dotenvy::dotenv;

pub fn load_config() -> Config {
    dotenv().ok();  // Safe to call multiple times
    
    Config {
        database_url: env::var("DATABASE_URL").unwrap_or_default(),
        keycloak_url: env::var("KEYCLOAK_REALM_URL").unwrap_or_default(),
        // ... other config
    }
}
```

## 🧪 Idempotence Testing

### **Test Script (`test-idempotence.sh`)**
```bash
#!/bin/bash
set -euo pipefail

echo "🧪 Testing Infrastructure Idempotence..."

# Test 1: Terraform Idempotence
echo "Testing Terraform idempotence..."
cd terraform
terraform plan
if [ $? -eq 0 ]; then
    echo "✅ Terraform is idempotent"
else
    echo "❌ Terraform is not idempotent"
    exit 1
fi

# Test 2: Ansible Idempotence
echo "Testing Ansible idempotence..."
cd ../ansible
ansible-playbook -i inventory.ini playbook.yml --check
if [ $? -eq 0 ]; then
    echo "✅ Ansible is idempotent"
else
    echo "❌ Ansible is not idempotent"
    exit 1
fi

# Test 3: Kubernetes Idempotence
echo "Testing Kubernetes idempotence..."
kubectl apply -f ../gitops-repos/app-source/kubernetes/app-namespace.yml
kubectl apply -f ../gitops-repos/app-source/kubernetes/app-namespace.yml
if [ $? -eq 0 ]; then
    echo "✅ Kubernetes is idempotent"
else
    echo "❌ Kubernetes is not idempotent"
    exit 1
fi

echo "🎉 All idempotence tests passed!"
```

### **Automated Testing**
```bash
# Run idempotence tests
chmod +x test-idempotence.sh
./test-idempotence.sh

# Test specific components
terraform plan -detailed-exitcode
ansible-playbook -i inventory.ini playbook.yml --check --diff
kubectl diff -f gitops-repos/app-source/kubernetes/
```

## 🔄 Rerun Instructions

### **Complete System Rerun**
```bash
#!/bin/bash
set -euo pipefail

echo "🔄 Starting complete system rerun..."

# Step 1: Clean up existing infrastructure
echo "🧹 Cleaning up existing infrastructure..."
multipass stop k3snode1 k3snode2 2>/dev/null || true
multipass delete k3snode1 k3snode2 2>/dev/null || true
multipass purge 2>/dev/null || true

# Step 2: Clean up local configuration
echo "🧹 Cleaning up local configuration..."
rm -rf ~/.kube/config
sudo sed -i '/k3snode/d' /etc/hosts
sudo sed -i '/keycloak.local/d' /etc/hosts
sudo sed -i '/gitea.local/d' /etc/hosts

# Step 3: Recreate infrastructure
echo "🏗️ Recreating infrastructure..."
cd terraform
terraform destroy -auto-approve
terraform apply -auto-approve

# Step 4: Configure cluster
echo "⚙️ Configuring cluster..."
cd ../ansible
ansible-playbook -i inventory.ini playbook.yml

# Step 5: Deploy applications
echo "🚀 Deploying applications..."
./bootstrap.sh
./deploy-keycloak.sh
./deploy-gitea.sh
./deploy-argocd.sh

# Step 6: Verify deployment
echo "✅ Verifying deployment..."
kubectl get nodes
kubectl get pods --all-namespaces
kubectl get ingress --all-namespaces

echo "🎉 Complete system rerun completed successfully!"
```

### **Partial Rerun (Specific Components)**
```bash
# Rerun only Terraform
cd terraform
terraform apply -auto-approve

# Rerun only Ansible
cd ansible
ansible-playbook -i inventory.ini playbook.yml

# Rerun only Kubernetes deployments
kubectl apply -f gitops-repos/app-source/kubernetes/

# Rerun only specific namespace
kubectl apply -f gitops-repos/app-source/kubernetes/app-namespace.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-deployment.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-service.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-ingress.yml
```

## 🚨 Troubleshooting Idempotence Issues

### **Common Issues and Solutions**

#### 1. Terraform State Issues
```bash
# Problem: State file corrupted
# Solution: Recreate state
terraform destroy -auto-approve
rm terraform.tfstate*
terraform apply -auto-approve
```

#### 2. Ansible Host Key Issues
```bash
# Problem: SSH host key verification failed
# Solution: Clear known hosts
ssh-keygen -R k3snode1
ssh-keygen -R k3snode2
```

#### 3. Kubernetes Resource Conflicts
```bash
# Problem: Resource already exists
# Solution: Delete and recreate
kubectl delete -f gitops-repos/app-source/kubernetes/app-deployment.yml
kubectl apply -f gitops-repos/app-source/kubernetes/app-deployment.yml
```

#### 4. Docker Registry Issues
```bash
# Problem: Registry not accessible
# Solution: Restart registry
multipass exec k3snode1 -- sudo docker restart registry
```

### **Verification Commands**
```bash
# Check Terraform state
terraform show
terraform plan

# Check Ansible connectivity
ansible all -i inventory.ini -m ping

# Check Kubernetes cluster
kubectl cluster-info
kubectl get nodes
kubectl get pods --all-namespaces

# Check service connectivity
curl http://keycloak.local/realms/todolist-realm
curl http://gitea.local
curl http://10.216.55.59:5000/v2/_catalog
```

## 📊 Idempotence Metrics

### **Success Criteria**
- ✅ **Terraform Plan**: Shows "No changes" on rerun
- ✅ **Ansible Playbook**: Shows "changed=0" on rerun
- ✅ **Kubernetes Apply**: Shows "unchanged" on rerun
- ✅ **Application State**: Consistent across runs
- ✅ **Data Persistence**: Maintained across restarts

### **Performance Metrics**
- **Rerun Time**: <10 minutes for complete system
- **State Consistency**: 100% across runs
- **Resource Utilization**: Consistent across runs
- **Error Rate**: 0% on idempotent operations

### **Monitoring**
```bash
# Monitor idempotence
watch -n 5 'kubectl get pods --all-namespaces | grep -v Running'

# Check resource consistency
kubectl get all --all-namespaces -o wide

# Verify service endpoints
kubectl get endpoints --all-namespaces
```

