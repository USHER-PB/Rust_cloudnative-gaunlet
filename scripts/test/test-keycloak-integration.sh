#!/bin/bash

# Test script for Day 8: Keycloak Integration
echo "🧪 Testing Keycloak Integration for Day 8..."

# Configuration
# Admin (Keycloak master realm) credentials
ADMIN_USERNAME="admin"
ADMIN_PASSWORD="admin"

# Standard application user credentials
USERNAME="testuser"
PASSWORD="testpass123"

# Endpoints and client config
KEYCLOAK_URL="http://keycloak.local"
REALM="todolist-realm"
CLIENT_ID="todolist-api"
TODOLIST_API="http://app.local/api"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Helper: get Keycloak admin token
get_admin_token() {
    print_status "Getting Keycloak admin token..."
    curl -s -X POST "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
      -H "Content-Type: application/x-www-form-urlencoded" \
      -d "grant_type=password" \
      -d "client_id=admin-cli" \
      -d "username=$ADMIN_USERNAME" \
      -d "password=$ADMIN_PASSWORD" | jq -r '.access_token // empty'
}

# Helper: get client secret from Keycloak admin API
get_client_secret_from_keycloak() {
    local admin_token="$1"
    print_status "Fetching client secret from Keycloak admin API..."
    local client_id
    client_id=$(curl -s -H "Authorization: Bearer $admin_token" \
      "$KEYCLOAK_URL/admin/realms/$REALM/clients?clientId=$CLIENT_ID" | jq -r '.[0].id // empty')
    if [ -z "$client_id" ] || [ "$client_id" = "null" ]; then
        print_error "Client $CLIENT_ID not found in realm $REALM"
        return 1
    fi
    curl -s -H "Authorization: Bearer $admin_token" \
      "$KEYCLOAK_URL/admin/realms/$REALM/clients/$client_id/client-secret" | jq -r '.value // empty'
}

echo "🔍 Step 1: Check if Keycloak is accessible..."
if curl -s -f "$KEYCLOAK_URL" > /dev/null; then
    print_status "Keycloak is accessible at $KEYCLOAK_URL"
else
    print_error "Keycloak is not accessible at $KEYCLOAK_URL"
    echo "   Make sure Keycloak is deployed and running"
    exit 1
fi

echo ""
echo "🔑 Step 2: Get client secret from Keycloak (admin API)..."
ADMIN_TOKEN=$(get_admin_token)
if [ -z "$ADMIN_TOKEN" ]; then
    print_error "Failed to get admin token. Check ADMIN_USERNAME/ADMIN_PASSWORD."
    exit 1
fi
CLIENT_SECRET=$(get_client_secret_from_keycloak "$ADMIN_TOKEN")
if [ -z "$CLIENT_SECRET" ]; then
    print_error "Failed to get client secret from Keycloak admin API"
    exit 1
fi
print_status "Client secret retrieved successfully"

echo ""
echo "🔑 Step 3: Get access token from Keycloak..."
TOKEN_RESPONSE=$(curl -s -X POST "$KEYCLOAK_URL/realms/$REALM/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=$USERNAME&password=$PASSWORD&grant_type=password&client_id=$CLIENT_ID&client_secret=$CLIENT_SECRET")

if echo "$TOKEN_RESPONSE" | grep -q "access_token"; then
    ACCESS_TOKEN=$(echo "$TOKEN_RESPONSE" | jq -r '.access_token')
    print_status "Successfully obtained access token"
    echo "   Token (first 50 chars): ${ACCESS_TOKEN:0:50}..."
else
    print_error "Failed to get access token"
    echo "   Response: $TOKEN_RESPONSE"
    echo ""
    echo "   Troubleshooting:"
    echo "   1. Make sure the realm '$REALM' exists"
    echo "   2. Make sure the client '$CLIENT_ID' is configured"
    echo "   3. Make sure the user '$USERNAME' exists with password '$PASSWORD'"
    echo "   4. Check if client secret is correct"
    exit 1
fi

echo ""
echo "🌐 Step 4: Test API endpoint with Keycloak token (list/create/list)..."

# List tasks
LIST1=$(curl -s -w "\n%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" "$TODOLIST_API/tasks")
HTTP1=$(echo "$LIST1" | tail -n1)
BODY1=$(echo "$LIST1" | head -n -1)

# Create task
CREATE=$(curl -s -w "\n%{http_code}" -X POST -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" \
  -d '{"title":"Gauntlet task"}' "$TODOLIST_API/tasks")
HTTP_C=$(echo "$CREATE" | tail -n1)
BODY_C=$(echo "$CREATE" | head -n -1)

# List again
LIST2=$(curl -s -w "\n%{http_code}" -H "Authorization: Bearer $ACCESS_TOKEN" "$TODOLIST_API/tasks")
HTTP2=$(echo "$LIST2" | tail -n1)
BODY2=$(echo "$LIST2" | head -n -1)

if [ "$HTTP1" = "200" ] && [ "$HTTP_C" = "200" ] && [ "$HTTP2" = "200" ]; then
    print_status "API list/create/list flow successful (200/200/200)"
    echo "   First list: $BODY1"
    echo "   Create resp: $BODY_C"
    echo "   Second list: $BODY2"
else
    print_error "API flow failed (list:$HTTP1 create:$HTTP_C list2:$HTTP2)"
    echo "   First list: $BODY1"
    echo "   Create resp: $BODY_C"
    echo "   Second list: $BODY2"
    echo ""
    echo "   Troubleshooting:"
    echo "   1. Ensure app ingress is app.local and reachable"
    echo "   2. Verify Keycloak token audience/issuer matches app"
    echo "   3. Check DB connectivity and migrations"
fi

echo ""
echo "🎯 Day 8 Test Summary:"
echo "   ✅ Keycloak accessible: $KEYCLOAK_URL"
echo "   ✅ Client secret retrieved: ${CLIENT_SECRET:0:10}..."
echo "   ✅ Token obtained: ${ACCESS_TOKEN:0:20}..."
echo "   $(if [ "$HTTP1" = "200" ] && [ "$HTTP_C" = "200" ] && [ "$HTTP2" = "200" ]; then echo "✅ API integration working"; else echo "❌ API integration needs work"; fi)"
echo ""
echo "📋 Next steps if tests fail:"
echo "   1. Check Keycloak realm and client configuration"
echo "   2. Verify user credentials"
echo "   3. Update Rust app to use Keycloak JWT validation"
echo "   4. Check network connectivity between services"
echo "   5. Verify environment variables in the app deployment"
echo ""
echo "🎉 If all tests pass, you've completed Day 8!"
echo "   Next: Move to Day 9-10 (GitOps with Gitea and ArgoCD)"

