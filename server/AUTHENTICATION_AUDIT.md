# Server authentication audit — November 30, 2026

## Assessment

Keep the current authentication module. The existing password checks, signed access tokens, hashed refresh tokens, and Redis OTP controls do not need a rewrite. The fixes below address consistency at the credential, OTP, and session boundaries. The most important remaining work is revocation of an entire login session, including its issued access tokens.

This review traced the Go composition root through route security, passenger and driver login and registration, password reset, email change, refresh/logout, HTTP principals, admin access, and WebSocket authentication. It followed persistence into PostgreSQL and Redis and checked the shared mobile refresh provider for compatibility. It did not verify a live deployment, email-provider delivery, or device behavior. No external target was tested.

## Addressed in this review

| Priority | Finding and resulting control | Evidence |
| --- | --- | --- |
| High | A recovery code now authorizes only the account and credential state that requested it. Pending passenger verification likewise authorizes the exact signup attempt, and resending no longer rewrites its data. | [Password reset](internal/modules/auth/app/otp_password_reset.go), [email change](internal/modules/auth/app/otp_email_change.go), [signup verification](internal/modules/auth/app/otp_verification.go) |
| High | Password reset and email change now commit together with refresh-token revocation. The credential update checks the authorized state under the same account lock used by rotation, so a concurrent refresh cannot leave a usable replacement behind. | [Account repository](internal/modules/auth/adapter/postgres/user_repository.go), [refresh repository](internal/modules/auth/adapter/postgres/session_store.go) |
| Medium | A missing stored password always rejects login. The dummy comparison affects timing only. | [Login service](internal/modules/auth/app/authenticate.go) |
| Medium | The general and role-specific login routes now share a hashed, normalized email quota in addition to the existing IP/subnet quota. Both use the configured authentication rate window. | [Login handler](internal/modules/auth/transport/http/handler.go), [route security](internal/platform/httpx/middleware/route_security.go) |

## Remaining priorities

1. **Track and revoke an entire login session.** The refresh store retains a 30-second rotation grace period for compatibility and does not track lineage across replacements. Logout revokes the submitted token, not its replacements. Use a stable per-login session identity, revoke its descendants as a unit, and define retry and replay behavior with the mobile and admin clients before changing the grace period. [Refresh queries](db/queries/refresh_sessions.sql) · [Mobile token provider](../packages/foundation/lib/src/auth/token_provider.dart)
2. **Enforce revocation for issued access tokens and connections.** Generic HTTP authentication validates the signed JWT, not the associated account or session's current state. WebSocket connections have a token-expiry deadline, not a revocation signal. Logout, password reset, and suspension therefore do not universally end already-issued access immediately; the token lifetime is 30 minutes. Apply the same session check to HTTP and WebSocket authentication and test already-connected clients. [JWTs](internal/platform/security/jwt.go) · [HTTP authentication](internal/platform/httpx/middleware/auth.go) · [WebSocket handler](internal/platform/ws/handler.go)
3. **Require separate assurance for admins.** The backend authorizes a normal account token by configured user-ID allowlist. No administrator-specific MFA requirement was found in the Go routes. Verify any upstream access policy and require MFA-backed privileged sessions at the backend. [Admin routes](internal/modules/admin/transport/http/routes.go) · [Admin authorizer](internal/platform/security/admin.go)
4. **Correlate enrollment across client and server.** The server now binds a code to one pending attempt, but clients still request resends by email. Use an opaque signup-attempt identifier in both resend and verification, or set the password only after proving email ownership. [Signup routes](internal/modules/auth/transport/http/routes.go)

## Validation and rollout

- Race-enabled authentication, HTTP contract, security, middleware, and composition-root suites passed. PostgreSQL cases ran on a fresh migrated database and covered concurrent rotation and stale credential writes. The Redis OTP integration cases ran on a temporary loopback Redis-compatible instance.
- Server-wide `go vet ./...`, `go tool sqlc compile`, and whitespace checks passed. No schema migration or request/response format change is needed.
- Allow in-flight signup, reset, and email-change codes to be resent/reissued during rollout because their Redis keys changed. Existing access and refresh tokens keep their formats.
- References: [OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), [OWASP Session Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), and [RFC 9700 §4.14](https://datatracker.ietf.org/doc/html/rfc9700#section-4.14) as refresh-token design guidance, not a claim that this API implements OAuth.
