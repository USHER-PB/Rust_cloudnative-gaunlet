# Authentication Flow Diagram

```mermaid
sequenceDiagram
    participant U as 👤 User
    participant B as 🌐 Browser
    participant KC as 🔐 Keycloak
    participant API as 🦀 Rust API
    participant DB as 🗄️ PostgreSQL

    %% Initial Authentication Flow
    Note over U,DB: JWT Authentication Flow

    %% Step 1: User Login Request
    U->>B: 1. Access protected resource
    B->>KC: 2. Redirect to Keycloak login
    Note over KC: keycloak.local/realms/todolist-realm

    %% Step 2: Keycloak Authentication
    KC->>U: 3. Present login form
    U->>KC: 4. Submit credentials (testuser/testpass)
    
    %% Step 3: Token Generation
    KC->>KC: 5. Validate credentials
    KC->>KC: 6. Generate JWT tokens
    Note over KC: Access Token + Refresh Token

    %% Step 4: Token Response
    KC->>B: 7. Return JWT tokens
    Note over B: Store tokens in browser

    %% Step 5: API Request with Token
    B->>API: 8. API request with Bearer token
    Note over API: Authorization: Bearer <jwt_token>

    %% Step 6: Token Validation
    API->>KC: 9. Validate JWT token
    Note over KC: Check signature & expiration
    KC->>API: 10. Token validation response

    %% Step 7: Database Query
    alt Token Valid
        API->>DB: 11. Query database
        DB->>API: 12. Return data
        API->>B: 13. Return API response
        B->>U: 14. Display data
    else Token Invalid
        API->>B: 15. Return 401 Unauthorized
        B->>KC: 16. Redirect to login
    end

    %% Token Refresh Flow
    Note over U,DB: Token Refresh Flow (Optional)

    B->>KC: 17. Refresh token request
    KC->>KC: 18. Validate refresh token
    KC->>B: 19. Return new access token
    B->>API: 20. Retry API request with new token
```

## Authentication Components

### 🔐 **Keycloak Configuration**

#### Realm Setup
```yaml
Realm: todolist-realm
URL: http://keycloak.local/realms/todolist-realm
```

#### Client Configuration
```yaml
Client ID: todolist-api
Client Secret: [Generated Secret]
Access Type: confidential
Valid Redirect URIs: http://todolist-api.local/*
```

#### User Management
```yaml
Username: testuser
Password: testpass
Roles: [user, admin]
```

### 🦀 **Rust API JWT Integration**

#### Token Validation
```rust
// JWT validation in auth.rs
pub async fn validate_jwt(token: &str) -> Result<Claims, AuthError> {
    let jwks_url = "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/certs";
    let jwks = fetch_jwks(jwks_url).await?;
    let token_data = decode::<Claims>(token, &jwks, &Validation::default())?;
    Ok(token_data.claims)
}
```

#### Protected Endpoints
```rust
// Middleware for JWT protection
pub async fn jwt_middleware(
    req: ServiceRequest,
    srv: &dyn Service<ServiceRequest, Response = ServiceResponse, Error = Error>,
) -> Result<ServiceResponse, Error> {
    let token = extract_token_from_header(&req)?;
    validate_jwt(&token).await?;
    srv.call(req).await
}
```

### 🔑 **JWT Token Structure**

#### Access Token Payload
```json
{
  "iss": "http://keycloak.local/realms/todolist-realm",
  "aud": "todolist-api",
  "sub": "user-uuid",
  "preferred_username": "testuser",
  "realm_access": {
    "roles": ["user", "admin"]
  },
  "exp": 1640995200,
  "iat": 1640991600
}
```

#### Token Claims
- **iss**: Issuer (Keycloak realm)
- **aud**: Audience (API client)
- **sub**: Subject (user identifier)
- **preferred_username**: Username
- **realm_access**: User roles
- **exp**: Expiration time
- **iat**: Issued at time

## Security Features

### 🛡️ **Token Security**
- **RS256 Algorithm**: Asymmetric encryption with public/private keys
- **Short Expiration**: Access tokens expire in 5 minutes
- **Refresh Tokens**: Long-lived tokens for token renewal
- **Token Revocation**: Immediate invalidation on logout

### 🔒 **API Protection**
- **Bearer Token Authentication**: Standard HTTP header format
- **Role-Based Access**: Different permissions per user role
- **Rate Limiting**: Protection against brute force attacks
- **CORS Configuration**: Controlled cross-origin requests

### 🌐 **Network Security**
- **mTLS Encryption**: Service-to-service communication (Day 11 - to be implemented)
- **Ingress TLS**: HTTPS termination at Traefik
- **Network Policies**: Pod-to-pod communication restrictions
- **Secret Management**: Encrypted storage of sensitive data

## Testing Authentication

### 🧪 **Manual Testing**

#### 1. Get Authentication Token
```bash
curl -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=YOUR_CLIENT_SECRET"
```

#### 2. Test Protected Endpoint
```bash
curl -H "Authorization: Bearer $TOKEN" \
  http://todolist-api.local/api/tasks
```

#### 3. Test Invalid Token
```bash
curl -H "Authorization: Bearer invalid_token" \
  http://todolist-api.local/api/tasks
# Expected: 401 Unauthorized
```

### 🔧 **Automated Testing**

#### Integration Test Script
```bash
#!/bin/bash
# test-keycloak-integration.sh

# Get token
TOKEN=$(curl -s -X POST "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=testuser&password=testpass&grant_type=password&client_id=todolist-api&client_secret=$CLIENT_SECRET" | jq -r '.access_token')

# Test API endpoints
curl -H "Authorization: Bearer $TOKEN" http://todolist-api.local/api/tasks
curl -H "Authorization: Bearer $TOKEN" -X POST http://todolist-api.local/api/tasks \
  -H "Content-Type: application/json" \
  -d '{"title": "Test Task", "description": "Test Description"}'
```

## Troubleshooting Authentication

### 🚨 **Common Issues**

#### 1. Token Validation Failures
```bash
# Check Keycloak JWKS endpoint
curl http://keycloak.local/realms/todolist-realm/protocol/openid-connect/certs

# Verify token format
echo $TOKEN | base64 -d
```

#### 2. CORS Issues
```yaml
# Keycloak client configuration
Web Origins: http://todolist-api.local
Valid Redirect URIs: http://todolist-api.local/*
```

#### 3. Network Connectivity
```bash
# Test Keycloak connectivity from API pod
kubectl exec -it deployment/todolist-api-deployment -n todolist-api -- \
  curl http://keycloak.local/realms/todolist-realm/protocol/openid-connect/certs
```

### 📊 **Monitoring Authentication**

#### Keycloak Admin Console
- **URL**: http://keycloak.local/admin
- **Username**: admin
- **Password**: [Generated during setup]

#### Authentication Metrics
- **Login Success Rate**: Monitor failed authentication attempts
- **Token Validation Time**: Performance of JWT validation
- **Active Sessions**: Current authenticated users
- **Error Rates**: Authentication failure patterns