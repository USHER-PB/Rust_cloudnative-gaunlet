#!/bin/bash

echo "🚀 Starting Multipass Environment Setup Script..."

# --- Configuration Variables ---
TERRAFORM_ROOT_DIR="./terraform" # The directory where Terraform files will live

# --- 1. Check and Install Multipass ---
echo "--- Checking for Multipass installation ---"
if ! command -v multipass &> /dev/null
then
    echo "Multipass not found. Installing via Snap..."
    sudo snap install multipass --classic
    if [ $? -eq 0 ]; then
        echo "Multipass installed successfully."
    else
        echo "Error: Failed to install Multipass. Please check your snap installation."
        exit 1
    fi
else
    echo "Multipass is already installed."
fi

# Ensure Multipass service is running
echo "--- Ensuring Multipass service is running ---"
# Attempt to restart to ensure it's fresh, suppressing errors if it's not running initially
multipass restart 2>/dev/null || true
# Check actual status
if ! multipass list &> /dev/null; then
    echo "Error: Multipass service is not running or not accessible. Please check your Multipass installation."
    exit 1
fi
echo "Multipass service is running."

# --- 2. Clean up previous Multipass/Terraform state ---
echo "--- Cleaning up previous Multipass/Terraform state ---"
# Stop and delete any existing Multipass VMs named k3snode1 or k3snode2
# multipass stop k3snode1 k3snode2 2>/dev/null || true
# multipass delete k3snode1 k3snode2 2>/dev/null || true
# multipass purge 2>/dev/null || true

# Remove old Terraform state files and cache if the directory exists
if [ -d "$TERRAFORM_ROOT_DIR" ]; then
    echo "Removing old Terraform state from $TERRAFORM_ROOT_DIR..."
    rm -rf "$TERRAFORM_ROOT_DIR/.terraform" "$TERRAFORM_ROOT_DIR/.terraform.lock.hcl" "$TERRAFORM_ROOT_DIR/terraform.tfstate*"
fi


# --- 5. Instructions for the user ---
echo ""
echo "--- Setup Complete ---"



