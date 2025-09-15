#!/bin/bash

# Deploy Keycloak for Day 8: Bow Before Keycloak
echo "🚀 Deploying Keycloak for Day 8..."

# Apply namespace first
echo "📁 Creating Keycloak namespace..."
kubectl apply -f kubernetes/keycloak/keycloak-namespace.yaml

# Apply deployment
echo "🏗️ Deploying Keycloak..."
kubectl apply -f kubernetes/keycloak/keycloak-deployment.yaml

# Apply ingress
echo "🌐 Creating Keycloak ingress..."
kubectl apply -f kubernetes/keycloak/keycloak-ingress.yaml

# Wait for deployment to be ready
echo "⏳ Waiting for Keycloak to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/keycloak -n keycloak

# Check status
echo "📊 Checking Keycloak status..."
kubectl get pods -n keycloak
kubectl get svc -n keycloak
kubectl get ingress -n keycloak

echo "✅ Keycloak deployment complete!"
echo "🌐 Access Keycloak at: http://keycloak.local"
echo "👤 Admin credentials: admin / admin123"
echo ""
echo "Next steps:"
echo "1. Add keycloak.local to your /etc/hosts file"
echo "2. Access Keycloak admin console"
echo "3. Create a realm for your application"
echo "4. Configure a client for your Rust app"
echo "5. Create test users"

