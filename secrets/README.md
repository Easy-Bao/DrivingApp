# Secrets

Private keys live here and never leave this machine. Git ignores every file in this folder except this README.

## Firebase push notifications

1. Open the Firebase console, go to Project settings, then Service accounts.
2. Choose Generate new private key.
3. Save the downloaded file here as `firebase-service-account.json`.
4. Point the server at it with one of these, never both:
   - Native run: `FIREBASE_CREDENTIALS_FILE=/absolute/path/to/secrets/firebase-service-account.json` in the root `.env`.
   - Docker Compose: `FIREBASE_CREDENTIALS_BASE64=$(base64 -w0 secrets/firebase-service-account.json)` in the root `.env`.

Without a key the server starts with push notifications turned off.
