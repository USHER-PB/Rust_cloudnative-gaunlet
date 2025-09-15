#!/bin/bash

set -e

echo "🧪 Testing Todolist API Authentication and Endpoints..."

# Get client secret from Kubernetes
CLIENT_SECRET=$(kubectl get secret todolist-api-credentials -n todolist-api -o jsonpath='{.data.keycloak_client_secret}' | base64 -d)

echo "📋 Getting authentication token..."
TOKEN_RESPONSE=$(curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=todolist-api" \
  -d "client_secret=$CLIENT_SECRET" \
  -d "username=testuser" \
  -d "password=testpass123")

TOKEN=$(echo "$TOKEN_RESPONSE" | jq -r '.access_token')

if [ "$TOKEN" = "null" ] || [ -z "$TOKEN" ]; then
    echo "❌ Failed to get authentication token"
    echo "Response: $TOKEN_RESPONSE"
    exit 1
fi

echo "✅ Authentication token obtained: ${TOKEN:0:20}..."

echo "🏥 Testing health endpoint..."
HEALTH_RESPONSE=$(curl -s http://app.local/health)
echo "Health: $HEALTH_RESPONSE"

echo "📝 Testing list tasks endpoint..."
TASKS_RESPONSE=$(curl -s -H "Authorization: Bearer $TOKEN" http://app.local/api/tasks)
echo "Tasks: $TASKS_RESPONSE"

echo "➕ Testing create task endpoint..."
CREATE_RESPONSE=$(curl -s -X POST -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title":"Test Task","description":"This is a test task"}' \
  http://app.local/api/tasks)
echo "Create: $CREATE_RESPONSE"

echo "📋 Testing list tasks again..."
TASKS_RESPONSE2=$(curl -s -H "Authorization: Bearer $TOKEN" http://app.local/api/tasks)
echo "Tasks after create: $TASKS_RESPONSE2"

echo "🎉 API testing completed!"
