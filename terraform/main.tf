# main.tf for managing Multipass Virtual Machines with `local-exec`
# This file defines your k3snode1 and k3snode2 VMs using the null provider
# and a local-exec provisioner to directly run Multipass commands.

terraform {
  required_providers {
    # The 'null' provider allows us to run local commands
    null = {
      source = "hashicorp/null"
    }
  }
}

# The null_resource allows us to run commands without managing a specific resource.
# We will use this to launch our Multipass VMs.
resource "null_resource" "k3s_nodes" {
  count = 2 # We want to launch two VMs

  # The `local-exec` provisioner runs a command on the machine where Terraform is executed.
  provisioner "local-exec" {
    # This command launches a new Multipass VM with the specified name and resources.
    command = "multipass launch 22.04 --name k3snode${count.index + 1} --cpus 2 --mem 5G --disk 30G"
  }
}

# This resource installs Docker on both of our K3s nodes.
# It uses a local-exec provisioner to run a shell script.
# This must run after the VMs are created and before the Docker registry is deployed.
resource "null_resource" "install_docker_on_k8s_nodes" {
  depends_on = [null_resource.k3s_nodes]

  provisioner "local-exec" {
    command = "bash ${path.module}/install_docker.sh"
  }
}

resource "null_resource" "update_host_etc_hosts" {
  depends_on = [null_resource.k3s_nodes]

  provisioner "local-exec" {
    command = <<EOT
      #!/bin/bash
      set -euo pipefail

      echo "Updating /etc/hosts on host machine..."

      K3SNODE1_IP=$(multipass info k3snode1 --format json | jq -r '.info[0].ipv4[0]')
      K3SNODE2_IP=$(multipass info k3snode2 --format json | jq -r '.info[0].ipv4[0]')

      if [ -z "$K3SNODE1_IP" ] || [ -z "$K3SNODE2_IP" ]; then
        echo "Error: Could not get IP addresses for k3snode1 or k3snode2. Skipping /etc/hosts update."
        exit 1
      fi

      HOSTS_ENTRIES="
$${K3SNODE1_IP}  k3snode1
$${K3SNODE2_IP}  k3snode2
$${K3SNODE1_IP}  keycloak.local
$${K3SNODE1_IP}  gitea.local
"
      # Remove old entries if they exist (to handle IP changes)
      sudo sed -i '/k3snode1/d' /etc/hosts
      sudo sed -i '/k3snode2/d' /etc/hosts
      sudo sed -i '/keycloak.local/d' /etc/hosts
      sudo sed -i '/gitea.local/d' /etc/hosts

      # Add new entries
      echo "$${HOSTS_ENTRIES}" | sudo tee -a /etc/hosts > /dev/null

      echo "Successfully updated /etc/hosts with new entries:"
      echo "$${HOSTS_ENTRIES}"
EOT
    interpreter = ["bash", "-c"]
  }
}

# This resource deploys a local Docker registry on k3snode1.
# It uses the null_resource and local-exec provisioner to run a command
# on your host machine after Docker is installed.
resource "null_resource" "docker_registry" {
  depends_on = [null_resource.install_docker_on_k8s_nodes, null_resource.update_host_etc_hosts] # Added dependency for hosts update

  provisioner "local-exec" {
    command = "multipass exec k3snode1 -- sudo docker run -d -p 5000:5000 --restart=always --name registry registry:2"
  }
}
