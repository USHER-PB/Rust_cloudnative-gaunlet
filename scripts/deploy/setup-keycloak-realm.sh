#!/bin/bash
# Day 8: Complete Keycloak Setup Script (Updated with user deletion)
# Automates: waiting for Keycloak, creating realm, client, user, client secret, updating K8s secret, fetching user token

set -euo pipefail

echo "🔐 Setting up Keycloak realm, client, and user for Day 8..."

# ================= CONFIG =================
KEYCLOAK_URL="http://keycloak.local"
ADMIN_USERNAME="admin"
ADMIN_PASSWORD="admin"

REALM_NAME="todolist-realm"
CLIENT_ID="todolist-api"
CLIENT_NAME="TodoList API"

USERNAME="testuser"
USER_PASSWORD="testpass123"
USER_EMAIL="test@example.com"

# ================= Colors =================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ================= Helper functions =================
print_status() { echo -e "${GREEN}[INFO]${NC} $1" >&2; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1" >&2; }
print_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }

# Wait until Keycloak is ready
wait_for_keycloak() {
  print_status "Waiting for Keycloak to be ready..."
  local max_attempts=30
  local attempt=1
  while [ $attempt -le $max_attempts ]; do
    if curl -s -f "$KEYCLOAK_URL" > /dev/null 2>&1; then
      print_status "Keycloak is accessible"
      return 0
    fi
    print_status "Attempt $attempt/$max_attempts: Keycloak not ready yet, waiting..."
    sleep 10
    ((attempt++))
  done
  print_error "Keycloak failed to become ready after $max_attempts attempts"
  return 1
}

# Get admin token
get_admin_token() {
  print_status "Getting admin access token (username: $ADMIN_USERNAME)..."
  local token_response
  token_response=$(curl -s -X POST "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "username=$ADMIN_USERNAME&password=$ADMIN_PASSWORD&grant_type=password&client_id=admin-cli")
  
  print_status "Keycloak token endpoint response: ${token_response:0:200}$( [ ${#token_response} -gt 200 ] && echo '...')"

  if echo "$token_response" | jq -e '.access_token' >/dev/null 2>&1; then
    local access_token
    access_token=$(echo "$token_response" | jq -r '.access_token')
    print_status "Admin token obtained (prefix: ${access_token:0:8}...)"
    echo "$access_token"
  else
    print_error "Failed to get admin token. Full response:"
    echo "$token_response"
    exit 1
  fi
}

# Create realm
create_realm() {
  local admin_token=$1
  print_status "Creating realm: $REALM_NAME"

  local exists_http
  exists_http=$(curl -s -o /dev/null -w "%{http_code}" -X GET \
    "$KEYCLOAK_URL/admin/realms/$REALM_NAME" \
    -H "Authorization: Bearer $admin_token" -H "Accept: application/json" || true)
  
  if [ "$exists_http" = "200" ]; then
    print_warning "Realm '$REALM_NAME' already exists (detected via GET)"
    return 0
  fi

  local realm_data=$(cat <<EOF
{
  "realm": "$REALM_NAME",
  "enabled": true
}
EOF
)

  local tmp_resp=$(mktemp)
  local http_code=$(curl -s -o "$tmp_resp" -w "%{http_code}" -X POST \
    "$KEYCLOAK_URL/admin/realms" \
    -H "Authorization: Bearer $admin_token" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$realm_data")

  if [ "$http_code" = "201" ]; then
    print_status "Realm '$REALM_NAME' created successfully"
  elif [ "$http_code" = "409" ]; then
    print_warning "Realm '$REALM_NAME' already exists"
  else
    print_error "Failed to create realm. HTTP $http_code"
    print_error "Response body:"
    cat "$tmp_resp"
    rm "$tmp_resp"
    exit 1
  fi
  rm "$tmp_resp"
}

# Create client
create_client() {
  local admin_token=$1
  print_status "Creating client: $CLIENT_ID"

  local client_data=$(cat <<EOF
{
  "clientId": "$CLIENT_ID",
  "name": "$CLIENT_NAME",
  "enabled": true,
  "publicClient": false,
  "clientAuthenticatorType": "client-secret",
  "redirectUris": ["http://todolist.local/*"],
  "webOrigins": ["http://todolist.local"],
  "standardFlowEnabled": true,
  "directAccessGrantsEnabled": true,
  "serviceAccountsEnabled": true
}
EOF
)
  local http_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
    "$KEYCLOAK_URL/admin/realms/$REALM_NAME/clients" \
    -H "Authorization: Bearer $admin_token" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$client_data")

  if [ "$http_code" = "201" ]; then
    print_status "Client '$CLIENT_ID' created successfully"
  elif [ "$http_code" = "409" ]; then
    print_warning "Client '$CLIENT_ID' already exists"
  else
    print_error "Failed to create client. HTTP $http_code"
    exit 1
  fi
}

# Get client secret
get_client_secret() {
  local admin_token=$1
  print_status "Getting client secret for: $CLIENT_ID"
  local client_response=$(curl -s -X GET "$KEYCLOAK_URL/admin/realms/$REALM_NAME/clients?clientId=$CLIENT_ID" \
    -H "Authorization: Bearer $admin_token" -H "Accept: application/json")
  local client_id=$(echo "$client_response" | jq -r '.[0].id')
  local secret_response=$(curl -s -X GET "$KEYCLOAK_URL/admin/realms/$REALM_NAME/clients/$client_id/client-secret" \
    -H "Authorization: Bearer $admin_token" -H "Accept: application/json")
  echo "$secret_response" | jq -r '.value'
}

# Delete user if exists
delete_user_if_exists() {
  local admin_token=$1
  local user_id
  user_id=$(curl -s -X GET "$KEYCLOAK_URL/admin/realms/$REALM_NAME/users?username=$USERNAME" \
    -H "Authorization: Bearer $admin_token" -H "Accept: application/json" | jq -r '.[0].id // empty')

  if [ -n "$user_id" ]; then
    print_status "Deleting existing user '$USERNAME' (id: $user_id)"
    curl -s -X DELETE "$KEYCLOAK_URL/admin/realms/$REALM_NAME/users/$user_id" \
      -H "Authorization: Bearer $admin_token"
  fi
}

# Create user
create_user() {
  local admin_token=$1
  print_status "Creating user: $USERNAME"
  local user_data=$(cat <<EOF
{
  "username": "$USERNAME",
  "email": "$USER_EMAIL",
  "firstName": "Test",
  "lastName": "User",
  "enabled": true,
  "emailVerified": true,
  "credentials": [
    { "type": "password", "value": "$USER_PASSWORD", "temporary": false }
  ]
}
EOF
)
  local http_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST \
    "$KEYCLOAK_URL/admin/realms/$REALM_NAME/users" \
    -H "Authorization: Bearer $admin_token" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json" \
    -d "$user_data")

  if [ "$http_code" = "201" ]; then
    print_status "User '$USERNAME' created successfully"
  elif [ "$http_code" = "409" ]; then
    print_warning "User '$USERNAME' already exists"
  else
    print_error "Failed to create user. HTTP $http_code"
    exit 1
  fi
}

# Update Kubernetes secret
update_k8s_secret() {
  local client_secret=$1
  print_status "Updating Kubernetes secret with client secret..."
  kubectl create secret generic todolist-api-credentials \
    --namespace=todolist-api \
    --from-literal=database_password="todolist123" \
    --from-literal=keycloak_client_secret="$client_secret" \
    --dry-run=client -o yaml | kubectl apply -f -
}

# Get user token for testing API
get_user_token() {
  local client_secret=$1
  print_status "Getting access token for user $USERNAME..."
  local token_response=$(curl -s -X POST "$KEYCLOAK_URL/realms/$REALM_NAME/protocol/openid-connect/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=password" \
    -d "client_id=$CLIENT_ID" \
    -d "client_secret=$client_secret" \
    -d "username=$USERNAME" \
    -d "password=$USER_PASSWORD")

  local access_token=$(echo "$token_response" | jq -r '.access_token')
  if [ "$access_token" = "null" ] || [ -z "$access_token" ]; then
    print_error "Failed to get user token: $token_response"
    exit 1
  fi
  echo "$access_token"
}

# Get client secret from Kubernetes secret
get_client_secret_from_k8s() {
  print_status "Retrieving client secret from Kubernetes..."
  local secret=$(kubectl get secret todolist-api-credentials -n todolist-api -o jsonpath='{.data.keycloak_client_secret}' 2>/dev/null | base64 -d)
  if [ -z "$secret" ]; then
    print_error "Could not retrieve client secret from Kubernetes"
    return 1
  fi
  echo "$secret"
}

# ================= Main =================
main() {
  wait_for_keycloak
  sleep 10

  local admin_token
  admin_token=$(get_admin_token)
  if [ -z "$admin_token" ] || [ ${#admin_token} -lt 20 ]; then
    print_error "Admin token invalid or empty. Aborting."
    exit 1
  fi

  create_realm "$admin_token"
  create_client "$admin_token"

  # Delete existing user first
  delete_user_if_exists "$admin_token"
  create_user "$admin_token"

  local client_secret=$(get_client_secret "$admin_token")
  update_k8s_secret "$client_secret"

  # Try to get client secret from K8s first, fallback to API call
  local k8s_client_secret
  k8s_client_secret=$(get_client_secret_from_k8s)
  if [ $? -eq 0 ] && [ -n "$k8s_client_secret" ]; then
    client_secret="$k8s_client_secret"
    print_status "Using client secret from Kubernetes"
  else
    print_status "Using client secret from Keycloak API"
  fi

  local user_token
  user_token=$(get_user_token "$client_secret")
  print_status "User token obtained (prefix: ${user_token:0:20}...)"

  print_status "🎉 Keycloak setup completed successfully!"
}

main "$@"
