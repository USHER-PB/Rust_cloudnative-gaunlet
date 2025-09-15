#!/bin/bash

# Test script to create a JWT token for testing the API
# This creates a simple JWT token that matches the expected structure

echo "🔐 Creating test JWT token for API testing..."

# Create a simple JWT token using a test secret
# This is for testing purposes only - in production, use real Keycloak tokens

# JWT Header
HEADER='{"alg":"HS256","typ":"JWT"}'

# JWT Payload with the expected claims structure
PAYLOAD='{
  "sub": "test-user-123",
  "email": "test@example.com",
  "preferred_username": "testuser",
  "exp": 9999999999,
  "realm_access": {
    "roles": ["user"]
  },
  "iss": "http://keycloak.local/realms/todolist-realm"
}'

# Test secret (same as in the app)
SECRET="your-secret-key-here"

# Encode header and payload
HEADER_B64=$(echo -n "$HEADER" | base64 -w 0 | tr -d '=' | tr '/+' '_-')
PAYLOAD_B64=$(echo -n "$PAYLOAD" | base64 -w 0 | tr -d '=' | tr '/+' '_-')

# Create signature (simplified for testing)
SIGNATURE=$(echo -n "${HEADER_B64}.${PAYLOAD_B64}" | openssl dgst -sha256 -hmac "$SECRET" -binary | base64 -w 0 | tr -d '=' | tr '/+' '_-')

# Create JWT token
JWT_TOKEN="${HEADER_B64}.${PAYLOAD_B64}.${SIGNATURE}"

echo "✅ Test JWT token created:"
echo "$JWT_TOKEN"
echo ""

# Test the API with this token
echo "🧪 Testing API with the JWT token..."

# Test health endpoint
echo "1️⃣ Testing health endpoint..."
curl -s http://localhost:8080/health | jq '.' 2>/dev/null || curl -s http://localhost:8080/health
echo ""

# Test creating a task
echo "2️⃣ Testing task creation..."
curl -X POST http://localhost:8080/api/tasks \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -d '{"title": "Test task from JWT token"}' | jq '.' 2>/dev/null || curl -X POST http://localhost:8080/api/tasks \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -d '{"title": "Test task from JWT token"}'
echo ""

# Test listing tasks
echo "3️⃣ Testing task listing..."
curl -s http://localhost:8080/api/tasks \
  -H "Authorization: Bearer $JWT_TOKEN" | jq '.' 2>/dev/null || curl -s http://localhost:8080/api/tasks \
  -H "Authorization: Bearer $JWT_TOKEN"
echo ""

echo "🎯 JWT token testing complete!"
