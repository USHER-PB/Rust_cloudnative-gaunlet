#!/bin/bash
# ==============================================================================
# Push all required project images into local registry on Multipass VM.
# Only pulls publicly available images, skips private ones.
# ==============================================================================

VM_NAME="k3snode1"
REGISTRY_PORT="30500"

# Project-required images (only what your project needs)
IMAGES=(
  "todolist_api:latest"               # Local Rust API image
  "postgres:15"                       # Public Postgres
  "postgres:16-uid2626"               # Local custom Postgres
  "ghcr.io/cloudnative-pg/cloudnative-pg:1.23.0"  # Public CNPG
  "quay.io/keycloak/keycloak:24.0.1"            # Public Keycloak
  "gitea/gitea:1.22.0"                          # Public Gitea
  "gitea/act_runner:0.2.7"                      # Public Act Runner
  "argoproj/argocd:v2.5.22"                     # Public ArgoCD
  "cr.l5d.io/linkerd/controller:stable-2.14.4" # Public Linkerd controller
  "cr.l5d.io/linkerd/proxy:stable-2.14.4"      # Public Linkerd proxy
  "cr.l5d.io/linkerd/web:stable-2.14.4"        # Public Linkerd web
  "cr.l5d.io/linkerd/policy-controller:stable-2.14.4" # Public
  "cr.l5d.io/linkerd/tap:stable-2.14.4"        # Public
  # Private Linkerd images skipped intentionally:
  # identity, destination, proxy-injector, sp-validator
)

echo "1. Getting VM IP for registry..."
VM_IP=$(multipass info "$VM_NAME" | grep "IPv4" | awk '{print $2}')
if [ -z "$VM_IP" ]; then
  echo "Error: Could not get IP for $VM_NAME"
  exit 1
fi

REGISTRY_URL="${VM_IP}:${REGISTRY_PORT}"
echo "   Found registry at $REGISTRY_URL"

# Loop through images
for IMAGE in "${IMAGES[@]}"; do
  echo "-------------------------------------------"
  echo "Processing image: $IMAGE"

  # Only pull if image is from public registry
  if [[ "$IMAGE" == "todolist_api:"* || "$IMAGE" == "postgres:16-uid2626" ]]; then
    echo "Skipping pull for local/custom image: $IMAGE"
  else
    echo "Pulling $IMAGE..."
    docker pull "$IMAGE"
    if [ $? -ne 0 ]; then
      echo "⚠️  Warning: Failed to pull $IMAGE, skipping..."
      continue
    fi
  fi

  # Tag for local registry
  IMAGE_BASENAME=$(basename "$IMAGE")
  FULL_IMAGE_NAME="${REGISTRY_URL}/${IMAGE_BASENAME}"

  echo "Tagging $IMAGE as $FULL_IMAGE_NAME"
  docker tag "$IMAGE" "$FULL_IMAGE_NAME"

  echo "Pushing $FULL_IMAGE_NAME"
  docker push "$FULL_IMAGE_NAME"
done

echo "✅ All project-required images pushed successfully!"
