# Launch runbook

## 1. Local acceptance before cloud work

Run the commands in the README. Test local mode, then API mode with the backend running. Test two guests in separate browser profiles. Add a 10,000-character synthetic reflection, reload, edit and delete it. Verify error recovery with the server stopped. Do not use the old Habit Tracker database to test.

## 2. Choose AWS services

The backend is a Java 21 container, so container-capable AWS compute is appropriate. Confirm account access, region, CPU/RAM, networking and monthly cost before creating resources. Amplify's bundled managed backend does not automatically include hosting an arbitrary Spring Boot server.

For Amplify managed PostgreSQL, first prove JDBC connectivity with TLS, AWS token acquisition, token renewal and connection-pool turnover in a disposable environment. AWS documents a token window and maximum connection lifetime; a fixed password in an environment variable is not a complete solution. Direct SQL connections bypass end-user row policies, so this API enforces ownership. Do not expose database IAM credentials to Flutter.

For a conventional alternative, use a separately managed RDS PostgreSQL database reachable only by the API's security group. Use least-privilege runtime credentials, a separate migration role if practical, TLS and tested backups. Provisioning and charges are not covered by this repository change. An EC2-hosted PostgreSQL container is another AWS-only prototype option, but requires durable volumes and independently tested off-instance backups.

## 3. Backend environment

- `DB_URL`: JDBC PostgreSQL connection string including appropriate TLS settings.
- `DB_USER` and `DB_PASSWORD`: server-side credentials; use AWS secrets management for production.
- `PORT`: default 8080; route HTTPS through the selected AWS service/reverse proxy.
- `ALLOWED_ORIGINS`: comma-separated exact frontend origins, without spaces or trailing slash. Include the actual Vercel origin and custom domain if used. Do not use `*` for public deployment.

Flyway applies versioned migrations at startup. Never edit an already applied migration; add another version. Back up before destructive schema changes. Test the release container against a new database and against an upgraded database. `/api/health` indicates the app process is running; add database-backed readiness and platform health checks before production operations.

The API already has bounded per-instance limits controlled by `GUESTS_PER_HOUR` (20) and `WRITES_PER_MINUTE` (120), returning HTTP 429 and Retry-After. These use the server-visible remote address and never trust arbitrary forwarded headers; a reverse proxy may make many visitors share that address. Before public use configure deployment-wide edge rate limits for guest creation and all writes, a bounded request-body size at the proxy, retention/session expiry policy, logs with no bearer tokens or private reflection text, alarms, and a privacy notice. Guests currently have no recovery, so explain storage loss. Restrict anonymous resource creation to the needs of the demo. Enable appropriate CSP after testing Flutter's required resources and font loading; do not paste a policy that breaks CanvasKit.

## 4. Build Flutter for the public API

```powershell
cd app
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=https://YOUR_API_DOMAIN/api
```

The endpoint is public build configuration, never a secret. Upload the contents of `build/web`; Flutter's Chrome/Edge development window is not itself a deployment.

## 5. Vercel

The simplest path is to build locally or in CI and deploy the generated static directory. The repository's `app/vercel.json` is for a project whose root is `app` and whose output is `build/web`. Vercel does not necessarily have Flutter installed in its default build image.

Two supported strategies:

1. Build with the pinned SDK in CI; download the `reptogether-web` artifact and deploy that static folder with Vercel CLI. When deploying the folder directly, add a static config with `outputDirectory` set to `.` and no build command; do not copy the app-root config unchanged.
2. Configure a Vercel build that explicitly installs/pins Flutter 3.41.5 before running pub get and build, then sets the output to `build/web`. Test the complete clean build, not an existing local build directory.

Use SPA route fallback, no-cache for index/bootstrap, correct asset MIME types, HTTPS and font availability. A `vercel.app` URL is sufficient; buying a custom domain is unnecessary for the assignment. The app's crew invite uses a `?crew=CODE` query parameter, which must survive the host rewrite.

## 6. Final public check

Open the public URL in an incognito browser. Complete onboarding without login. Log a move, add a reflection, reload and verify it. Invite a second guest and verify shared credits. Check deletion, no data leakage between sessions, a narrow viewport, desktop phone frame and mobile Safari where available. Stop/restart the backend and verify persistence. Label sample data. Record the frontend URL, API URL, release SHA and passing checks.

## 7. Rollback and submission

Keep the previous frontend deployment and backend image available. Revert code by redeploying the previous tested version; handle database changes using forward migrations/restores based on a documented backup. Never blindly roll back a database while newer code still writes to it.

Create the source ZIP from the same release commit as the public app. Add README, the ≤3-minute demo, a one-page user/decisions/next-improvements note and actual AI notes. Share the requested folder as Viewer and check all links from a signed-out session before the guide's deadline.
