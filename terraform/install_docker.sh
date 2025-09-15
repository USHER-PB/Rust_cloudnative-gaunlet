#!/bin/bash
      
set -e # Exit immediately if a command exits with a non-zero status

# Define the VMs to install Docker on
VMS=("k3snode1" "k3snode2")

# Loop through each VM and execute the Docker installation script
for vm in "${VMS[@]}"; do
  echo "Installing Docker on $vm..."
  multipass exec "$vm" -- bash -c '
    sudo apt-get update
    sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io
  '
  echo "Docker installation on $vm completed."
done
