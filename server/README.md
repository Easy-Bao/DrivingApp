# Go backend

This directory contains the Go modular monolith. The `internal/*` packages
own the business modules and their ports/adapters; `cmd/api` is the single
long-running application process that composes HTTP, WebSocket, persistence,
transient event delivery, and infrastructure adapters.

The other commands are one-shot developer tools:

- `cmd/migrate` applies the embedded, versioned PostgreSQL migration stream.
- `cmd/storage-migrate` copies, verifies, and contracts private objects in MinIO.
- `cmd/create-admin` creates the first admin console account, because sign-up
  never grants the admin role. It asks for the email, name, phone number and
  password, then sends them to the running API.

To create the first admin, add `ADMIN_SETUP_TOKEN` with at least 32 random
characters to the root `.env` (for example from `openssl rand -hex 32`), start
or restart the API, then run:

```sh
just create-admin
```

The API offers `POST /api/v1/admin/setup` only while the token is set, needs the
token in the `X-Admin-Setup-Token` header, and refuses once any admin account
exists. The API reads the token only when it starts, so restart it after
adding the token. The command checks that setup is open before asking for
anything, and needs `-url https://...` for an API on another machine. Remove
the token and restart the API afterwards. Without a terminal, pass `-email`,
`-name`, `-phone` and `-password-stdin`.

The SQL boundary is intentionally explicit. `db/migrations/`
is the runtime schema history applied by `cmd/migrate`; applied migrations
are immutable.
`db/schema/` is the compile-time schema input used by sqlc and must be updated
alongside a schema migration. `db/queries/` contains handwritten queries, and
generated query code is written to `internal/platform/database/sqlc/`.
Regenerate it with `just generate-sqlc` (or `cd server && go tool sqlc generate`).

For a schema change, add the versioned migration first, update the matching
sqlc schema definition, regenerate the checked-in client, and run the backend
validation gates before sharing the change with another environment.

### Monetary values

Monetary database and API fields use integer minor units: `₱100.00` is sent
and stored as `10000`. Names such as `fare_amount` and `driver_payout_amount`
omit the unit suffix, but never use floating-point values for money.

## DDD, hexagonal, and modular-monolith boundaries

Each `internal/modules/<module>` directory is a bounded module inside the one Go
process. Its domain package contains business state, invariants, and errors;
its application package (`app`) contains use cases and ports (`ports.go`);
its adapters translate those contracts to PostgreSQL, Redis, Mapbox, email, or
in-memory infrastructure; and its transport package maps HTTP/WebSocket
requests to application inputs.

The composition root is `internal/app`: it loads configuration, constructs
platform services and module adapters, injects ports, and registers routes.
`internal/platform` contains shared technical capabilities only, including
the PostgreSQL/sqlc boundary, Redis client, private object storage, event
envelopes, WebSocket hub, security, middleware, and resilience helpers.

The current module ownership is:

- `dispatch`: driver availability, bidding, offer acceptance, and assignment.
- `ride`: booking, lifecycle, settlement, and ride-scoped safety reports.
- `review`: completed-ride driver and passenger ratings, eligibility, and submission.
- `auth`: identity, authentication, sessions, tokens, OTPs, and password reset.
- `user`: passenger and driver profiles, avatar storage, and notifications.
- `admin`: administrative verification and back-office management.
- `driver`: driver onboarding, vehicle documents, and document verification.
- `places`: Mapbox-backed place search, nearby lookup, geocoding, reverse geocoding, route, and matrix calculation.
- `tracking`: real-time driver and passenger telemetry ingestion, presence caching, and active-ride location queries.
- `chat`: communication rooms and PostgreSQL-persisted, Redis-cached messaging for active rides.

There is no generic `realtime` business module. Chat and tracking own their
business behavior; the process-local event publisher and WebSocket hub belong
to `internal/platform`. All modules import the relevant feature ports,
and no domain or application package may depend on generated sqlc types,
pgx pools, or Redis clients.

## Native local development (default)

The native workflow runs the API on the host and starts PostgreSQL and Redis in
Docker. It stops only the Compose API container first, so the native API owns
the configured HTTP port without competing with the containerized API.

1. Copy `.env.example` to `.env` and set the database credentials,
   `DATABASE_URL`, and a JWT secret.
2. Start the API:

```sh
just server
```

This runs the equivalent of:

```sh
cd server
go run ./cmd/api
```

The public client URL is configured by `API_BASE_URL`. Its host and listening
port come from the environment (`API_HOST` and `API_PORT`); do not hard-code a
deployment URL in the application.
Native API binds to `API_HOST`, which defaults to `127.0.0.1`; set it to an
explicit private interface only when a reverse proxy or container network
requires it. Compose sets the container API host to `0.0.0.0` and publishes
the gateway through `GATEWAY_HOST`, which also defaults to loopback. Set
`GATEWAY_HOST` to an interface reachable by a physical development device
when LAN testing is required.
The API process owns REST, WebSocket, authentication, dispatch, rides,
location, chat, and admin routes.

Realtime events and the small assignment routing projection stay in memory for
the single-process deployment. PostgreSQL remains the authorization authority;
clients recover transient delivery gaps through REST snapshots. Redis is kept
for high-churn location state, provider caching, authentication workflow
artifacts, and request protection rather than as a required event broker.
Driver GEO members are swept from a companion expiry index, and passenger
coordinates expire automatically after a short active-ride window.

Docker Compose runs the migration binary after PostgreSQL is healthy and does
not start the API until that migration process exits successfully. Native
startup still requires `just db-migrate` to be run explicitly when the schema
has not already been migrated.

### Runtime protection and connection pools

Request limits use independent one-minute buckets so polling cannot consume an
active trip's telemetry allowance. Authentication defaults to 10 requests and
refresh-token exchange has its own 10-request bucket,
external location queries to 60, fare queries to 30, WebSocket connection
attempts to 30, telemetry to 600, other mutations to 120, and reads to 300.
Health checks and CORS preflight requests bypass the limiter. Public auth,
location, fare, and connection protection fails closed when Redis is
unavailable; authenticated reads, mutations, and telemetry continue to their
own handlers so a protection-store outage does not stop an active ride.

`TRUSTED_PROXY_CIDRS` is empty by default. Set it only to the exact proxy
networks that are allowed to supply forwarded client and protocol headers.
Headers sent by direct clients are discarded. This prevents address spoofing
without grouping every deployed user under a known reverse proxy's address.

The API uses one native PostgreSQL pool for repositories and health checks. The
pool defaults to 25 open and 10 idle connections, with a 30-minute connection
lifetime, a 5-minute idle lifetime, and a 5-second startup ping timeout. Tune
these using the `POSTGRES_*` values documented in `.env.example`; keep the idle
connection count no greater than the open connection count.

`REPORTING_TIMEZONE` defines the calendar day used by driver dashboard and
earnings summaries. It defaults to `Asia/Manila`; set an IANA timezone name
explicitly in every environment so native and container deployments report the
same daily totals.

Idempotency protection is limited to durable domain commands such as ride,
bid, profile, review, and chat mutations. Authentication, fare and location
queries, telemetry, online-presence updates, and binary document uploads do
not use the replay store. The shared mobile interceptor follows the same rule.

To apply the additive migration plan against native PostgreSQL:

```sh
just db-migrate
```

The long-running API process never changes the database schema. Run the
migration command once for each deployment before starting or replacing API
instances. Applied versions are recorded in `app_schema_migrations`; incompatible
legacy identifier types are rejected with an actionable error instead of being
renamed during application startup.

### Bounded read contracts

Trip history and passenger notifications use `limit` and `offset` query
parameters and return a stable envelope:

```json
{"items": [], "has_more": false, "next_offset": null}
```

Driver dashboard recovery uses `GET /api/v1/drivers/{id}/trips?scope=active`
instead of downloading completed history. Driver earnings use the dedicated
`GET /api/v1/drivers/{id}/earnings` summary, which projects only current-month
completion and payout fields. Passenger weekly activity totals come from
`GET /api/v1/passengers/{id}/activity-summary`, so they remain authoritative
when ride cards span multiple pages.

Passenger nearby-driver lookup first reads the bounded telemetry candidates,
then requests profiles for those IDs through `GET /api/v1/drivers/online?ids=`.
Authenticated `POST /api/v1/location/route` calculates a driving route.
Authenticated `POST /api/v1/location/matrix` accepts one origin and at most ten
destinations and returns `distances_km` and `durations_min`; it performs one
provider matrix request for multiple destinations and a directions request for
one destination.

### Canonical routes and compatibility aliases

New clients use `POST /api/v1/auth/register` with a `role`, `POST
/api/v1/auth/login` with a `role`, `POST /api/v1/fares/estimate`, `GET
/api/v1/passengers/me/home`, and the driver document routes under
`/api/v1/drivers/me/documents`. Role-specific auth routes, `POST
/api/v1/bids/fare`, `GET /api/v1/passenger/home`, and the singular
`/api/v1/driver/documents` routes remain available for existing clients. These
legacy routes return the same handler response with `Deprecation: true` and a
`Link` header pointing to the successor route. Upload query parameters are
preserved by the successor link.

### Verified email changes

Profile updates cannot change the account's email or phone number. Authenticated
email changes use the dedicated request and confirmation endpoints below; both
require the current bearer token.

`POST /api/v1/users/me/email/request` requires the current password and sends a
verification code to the proposed address:

```json
{"current_password":"current-password","email":"new@example.com"}
```

The endpoint returns `202 Accepted`. The current email remains active until the
code is confirmed. Codes expire after 10 minutes and are subject to the shared
OTP attempt limit.

`POST /api/v1/users/me/email/confirm` applies the change only after the code is
verified:

```json
{"email":"new@example.com","code":"123456"}
```

It returns `204 No Content` and sends a security notification to the previous
email address. A concurrent change or an address already assigned to another
account is rejected. Phone changes do not have a verification flow and remain
unavailable.

### Private uploads

Driver documents and passenger avatars are immutable private objects stored in
MinIO. PostgreSQL retains the opaque object keys and integrity metadata, while
feature tables retain ownership and workflow state. The binary data never uses
a local filesystem directory or Redis as a source of truth. Authorized
endpoints read objects only after the owning feature verifies the requesting
identity.

`POST /api/v1/drivers/me/documents?type=driver_license` accepts a raw PDF, JPEG, or
PNG body. The supported type values are `driver_license`,
`vehicle_registration`, `vehicle_insurance`, and `government_id`. The declared
media type must match the detected file signature; object size and checksum are
recorded with the immutable revision.

Drivers can list their own status and download only their own revisions.
The singular `/api/v1/driver/documents` routes remain deprecated aliases for
older clients.
Configured administrators can page the review queue, download a private object,
and make one final approve-or-reject decision:

- `GET /api/v1/drivers/me/documents/status`
- `GET /api/v1/drivers/{id}/photo` (passengers with a trip or live offer from that driver)
- `GET /api/v1/drivers/me/documents/{id}/content`
- `GET /api/v1/admin/documents?status=pending&limit=25&offset=0`
- `GET /api/v1/admin/documents/{id}/content`
- `PATCH /api/v1/admin/documents/{id}/review` with
  `{"status":"approved"}` or `{"status":"rejected"}`

Content responses are attachments with `Cache-Control: private, no-store`.
Metadata responses never expose private object keys or checksums.

#### Migrating existing objects

Before the first MinIO-only release, stop API instances that can still write
objects to PostgreSQL. Start PostgreSQL and MinIO, then run:

```sh
just objectstorage-migrate
```

The command applies the verification migration, copies legacy bytes to MinIO,
reads each copy back to verify its size, detected MIME type, and SHA-256, then
applies the guarded migration that drops PostgreSQL `content`. It refuses to
contract the table while any object lacks an external key or verification
timestamp. It can be rerun before contraction; failures leave the PostgreSQL
bytes available for another attempt.

After contraction, PostgreSQL backups no longer contain file copies. The
content down migration refuses to recreate an empty `content` column as if it
restored the bytes; restore objects from MinIO backups. Runtime reads validate
size, MIME type, and checksum and fail if MinIO is unavailable or an object is
invalid.

### Push notifications

Push notifications go through Firebase Cloud Messaging. They are off until the
API has a Firebase service account key:

1. In the Firebase console, open Project settings, then Service accounts, and
   choose Generate new private key.
2. Save the file as `secrets/firebase-service-account.json` at the repository
   root. The `secrets` folder is ignored by git.
3. For native runs, set `FIREBASE_CREDENTIALS_FILE` in `.env` to the full path
   of that file, such as
   `/home/me/DriveApp/secrets/firebase-service-account.json`.
   For Docker Compose, set `FIREBASE_CREDENTIALS_BASE64` to the output of
   `base64 -w0 secrets/firebase-service-account.json` instead.

The API logs whether push notifications are on when it starts. Signed-in apps
register their device with `PUT /api/v1/users/me/push-device` and remove it
with `DELETE /api/v1/users/me/push-device`, both with a JSON body such as
`{"token":"<firebase token>","platform":"android"}`. Tokens that Firebase
reports as unregistered are deleted automatically.

### Google sign-in

Both apps can sign in with Google. The app sends the Google ID token to
`POST /api/v1/auth/google` with `{"id_token":"...","role":"passenger"}` or
`"role":"driver"`. The API checks the token signature, issuer, expiry and
audience, and accepts only verified Google emails.

- An existing account with that email signs in. A passenger who never
  finished email verification is marked verified, because Google already
  confirmed the email.
- A new email gets `{"needsProfile":true,"email":"...","name":"..."}`. The app
  then sends the same request again with `phone` (and `vehicle_type` and
  `plate_number` for drivers), and the account is created without a password.
  Such users can add a password later with Forgot password.
- An email registered in the other app is refused with `409`. The answer only
  says the email is already registered, never which app it belongs to.

To turn it on, set `GOOGLE_CLIENT_IDS` in `.env` to the OAuth web client ID of
the Firebase project. It is listed as the `client_type` 3 entry in each app's
`google-services.json`, or under APIs and Services, Credentials, in the Google
Cloud console. Each Android build that signs in must have its SHA-1
fingerprint added to the Firebase app (Project settings, Your apps).

## Optional Docker Compose workflow

Docker Compose remains available for contributors who need the containerized
environment. `just server` without an action remains the native workflow;
`just server --start` and `just server --stop` manage the Compose API stack.

### Run on Windows with Docker Desktop

The Compose file starts PostgreSQL, Redis, a one-shot migration checkpoint, the
single `api` process, and the optional admin app. The API container is the
public HTTP and WebSocket entrypoint.

### Prerequisites

1. Install and start [Docker Desktop for Windows](https://www.docker.com/products/docker-desktop/).
2. In Docker Desktop settings, use Linux containers (the default) and allow the
   drive containing this repository to be shared if Docker Desktop asks.
3. Open PowerShell in the repository root.

### First start

```powershell
Copy-Item .env.example .env
notepad .env
docker compose up --build -d postgres-db redis migrate api
docker compose ps
$gatewayPort = ((Get-Content .env | Where-Object { $_ -match '^\s*GATEWAY_PORT\s*=' } | Select-Object -First 1) -replace '^\s*GATEWAY_PORT\s*=\s*', '').Trim()
Invoke-RestMethod "http://127.0.0.1:$gatewayPort/health"
```

Before starting, set `POSTGRES_PASSWORD` and replace `JWT_SECRET` in `.env`
with private values; the JWT secret must be at least 32 characters. Add
`MAPBOX_ACCESS_TOKEN` to enable location search and routing. SMTP values are
only needed when testing verification emails. The build context excludes
dotenv files; Compose still uses them to configure the running services.

The health command should return an object whose service is `api`.
`/health` and `/healthz` report only that the process is serving, so use them
for liveness probes. The readiness command is
`http://127.0.0.1:<GATEWAY_PORT>/readyz` and returns `503` until PostgreSQL,
Redis and the realtime subscriber are available; the API logs which of them
failed. The Compose health check runs `/app/healthcheck`, which asks the
readiness endpoint from inside the container. Compose gates API startup on the
successful migration checkpoint before the readiness endpoint is exposed.
API requests should use `http://127.0.0.1:<GATEWAY_PORT>/api/v1/...`.

The API container has a 30-second stop grace period. Allow at least that much
time in other orchestrators so the API can drain HTTP requests (up to 15 seconds),
wait for WebSocket clients to exit (up to 5 seconds), and close its dependencies.

### Optional admin web app

Start the admin app after the API is running:

```powershell
docker compose up --build -d admin-app
```

Then browse to the URL configured by `ADMIN_APP_ORIGIN`.

### Everyday commands

```powershell
# Follow API logs
docker compose logs -f api

# Rebuild after server code changes
docker compose up --build -d api

# Stop containers but preserve the PostgreSQL database and private uploads
docker compose down

# Stop containers and permanently delete the local database
docker compose down --volumes
```

### Host ports

| Service | Host port | Purpose |
| --- | --- | --- |
| API | `GATEWAY_PORT` | Public HTTP and WebSocket endpoint |
| Admin app (optional) | `ADMIN_APP_HOST_PORT` | Admin web interface |
| PostgreSQL | `POSTGRES_HOST_PORT` | Direct database access for local tooling |
| Redis | `REDIS_HOST_PORT` | Cache, location state, and request protection |

Change the corresponding values in `.env` if any of those ports are already
in use. PostgreSQL data is stored in the Docker-managed `postgres-data` volume
and survives a normal `docker compose down` command.

## Verify

```sh
cd server
go tool sqlc generate
go test ./...
go vet ./...
```

CI also verifies module checksums and generated queries, runs forward migrations
on an empty PostgreSQL database, and runs the unit and integration suites with
race detection. To run the database-backed suite locally, set
`TEST_DATABASE_URL` to a disposable PostgreSQL database that allows creating
schemas. The integration tests create and drop their own schemas; never point
them at a shared or production database.

```sh
go test -count=1 -shuffle=on -race -tags=integration ./...
```

Generated sqlc files are checked into the repository. Schema changes must be
reviewed with a versioned PostgreSQL migration before they are used by a shared
environment.
