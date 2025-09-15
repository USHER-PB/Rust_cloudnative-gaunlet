use actix_web::{dev::Payload, error, Error, FromRequest, HttpRequest};
use futures::future::{ready, Ready};
use jsonwebtoken::{decode, decode_header, Algorithm, DecodingKey, Validation};
use serde::Deserialize;
use serde_json::Value;

/// JWT claims structure expected from Keycloak
#[derive(Debug, Deserialize)]
#[allow(dead_code)]
pub struct Claims {
    pub sub: String,
    pub email: Option<String>,
    pub preferred_username: Option<String>,
    pub exp: usize,
    pub realm_access: Option<RealmAccess>, // ✅ roles support
}

#[derive(Debug, Deserialize)]
#[allow(dead_code)]
pub struct RealmAccess {
    pub roles: Vec<String>,
}

/// Custom KeycloakAuth type to wrap validated claims
pub struct KeycloakAuth(pub Claims);

/// Implement FromRequest trait for KeycloakAuth for bearer token validation
impl FromRequest for KeycloakAuth {
    type Error = Error;
    type Future = Ready<Result<Self, Self::Error>>;

    fn from_request(req: &HttpRequest, _: &mut Payload) -> Self::Future {
        // Extract authorization header
        let auth_header = req.headers().get("Authorization");

        if let Some(header_value) = auth_header {
            // Extract Bearer token value
            if let Ok(auth_str) = header_value.to_str() {
                if auth_str.starts_with("Bearer ") {
                    let token = auth_str.trim_start_matches("Bearer ");

                    // Get realm URL from environment variable
                    let realm_url = std::env::var("KEYCLOAK_JWKS_URL")
                        .unwrap_or_else(|_| "http://keycloak.local/realms/todolist-realm/protocol/openid-connect/certs".to_string());

                    // Create a blocking reqwest client to fetch the Keycloak public key
                    match reqwest::blocking::get(&realm_url) {
                        Ok(response) => {
                            let jwks_response = match response.text() {
                                Ok(text) => text,
                                Err(_) => {
                                    return ready(Err(error::ErrorUnauthorized(
                                        "Failed to get text from Keycloak JWKS response",
                                    )))
                                }
                            };

                            // Parse JWKS response to extract the public key
                            let jwks: Value = match serde_json::from_str(&jwks_response) {
                                Ok(jwks) => jwks,
                                Err(_) => {
                                    return ready(Err(error::ErrorUnauthorized(
                                        "Failed to parse JWKS response",
                                    )))
                                }
                            };

                            // Determine the correct key using JWT header kid
                            let kid_opt = match decode_header(token) {
                                Ok(hdr) => hdr.kid,
                                Err(_) => None,
                            };

                            let key = if let Some(ref kid) = kid_opt {
                                // Find key with matching kid
                                jwks["keys"]
                                    .as_array()
                                    .and_then(|keys| {
                                        keys.iter().find(|k| k["kid"].as_str() == Some(kid))
                                    })
                                    .or_else(|| {
                                        jwks["keys"].as_array().and_then(|keys| keys.first())
                                    })
                                    .unwrap_or(&Value::Null)
                            } else {
                                // Fallback to first key
                                jwks["keys"]
                                    .as_array()
                                    .and_then(|keys| keys.first())
                                    .unwrap_or(&Value::Null)
                            };

                            if key.is_null() {
                                return ready(Err(error::ErrorUnauthorized(
                                    "No suitable JWKS key found",
                                )));
                            }

                            // Get the x5c certificate chain (first certificate)
                            let cert = match key["x5c"].as_array().and_then(|certs| certs.first()) {
                                Some(cert) => cert.as_str().unwrap_or(""),
                                None => {
                                    return ready(Err(error::ErrorUnauthorized(
                                        "No x5c certificate found in JWKS key",
                                    )))
                                }
                            };

                            // Convert base64 to PEM format
                            let pem_cert = format!(
                                "-----BEGIN CERTIFICATE-----\n{}\n-----END CERTIFICATE-----",
                                cert
                            );

                            // Create DecodingKey for JWT validation
                            let decoding_key = match DecodingKey::from_rsa_pem(pem_cert.as_bytes())
                            {
                                Ok(key) => key,
                                Err(_) => {
                                    return ready(Err(error::ErrorUnauthorized(
                                        "Invalid public key from Keycloak realm",
                                    )))
                                }
                            };

                            // Setup JWT validation requirements
                            let mut validation = Validation::new(Algorithm::RS256);
                            validation.validate_exp = true;
                            validation.set_issuer(&[
                                "http://keycloak.local/realms/todolist-realm",
                                "http://keycloak.keycloak.svc.cluster.local/realms/todolist-realm",
                            ]);
                            validation.set_audience(&["account"]);

                            // Decode and validate JWT token
                            match decode::<Claims>(token, &decoding_key, &validation) {
                                Ok(token_data) => {
                                    return ready(Ok(KeycloakAuth(token_data.claims)))
                                }
                                Err(_) => {
                                    return ready(Err(error::ErrorUnauthorized(
                                        "Invalid or expired token",
                                    )))
                                }
                            };
                        }
                        Err(_) => {
                            return ready(Err(error::ErrorUnauthorized(
                                "Failed to fetch public key from Keycloak",
                            )))
                        }
                    }
                }
            }
        }

        // Return error if no valid token was found
        ready(Err(error::ErrorUnauthorized("Invalid or missing token")))
    }
}
