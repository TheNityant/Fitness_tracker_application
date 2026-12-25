# Launch runbook

## 1. Local acceptance before cloud work

From the existing Fitness_tracker_application checkout on Windows:

```powershell
git switch main
git pull --ff-only origin main
cd app
flutter pub get
flutter run -d edge --web-port 5300
```

For the connected preview, stop Flutter, run `.\mvnw.cmd spring-boot:run` from the backend directory in another terminal (JDK 21), then use this command from `app`:

```powershell
flutter run -d edge --web-port 5300 --dart-define=API_BASE_URL=http://localhost:8080/api
```

Use Edge because the supplied Windows doctor output already detects it. For release-mode local review add `--release` to that run command. Localhost and HTTPS support microphone access; an ordinary LAN HTTP address does not. Keep the same localhost port/origin when checking saved browser state.

Run the commands in the README. Test local mode, then API mode with the backend running. Test two guests in separate browser profiles. Add a 10,000-character synthetic reflection, reload, edit and delete it. Verify error recovery with the server stopped. Do not use the old Habit Tracker database to test.

## 2. Choose AWS services

The backend is a Java 21 container, so container-capable AWS compute is appropriate. For a new AWS account, evaluate **ECS Express Mode + RDS PostgreSQL**, rather than App Runner. AWS closed App Runner to new customers; its existing customers can continue. Express Mode provisions Fargate, a load balancer and supporting resources; it is not a free backend/database bundle. Check the underlying resource costs before choosing it.

A concrete AWS sequence:

1. Create a separate PostgreSQL database for this app in RDS; keep public access off. Configure backups, credentials and TLS. Allow port 5432 only from the API task security group.
2. Build `backend/Dockerfile` with the backend directory as Docker context, tag with the tested Git SHA and push to a private ECR repository. The Dockerfile runs Maven tests during its build.
3. Create an ECS Express Mode service using that image, execution/infrastructure roles and container port 8080. Configure its task networking to reach RDS. Ensure outbound HTTPS works for Gemini/OpenRouter; private subnets need suitable egress, which can add cost.
4. Supply the server environment listed below using secret references for credentials. Use PostgreSQL, not the container's default H2 file: container replacement can lose that local file.
5. Set the service health-check path to `/api/health`, wait for healthy tasks and verify its HTTPS API endpoint. This health endpoint is a liveness check, not a database-readiness guarantee.
6. Build/deploy the Flutter frontend with that HTTPS endpoint plus `/api`, set exact Vercel origins in `ALLOWED_ORIGINS`, then repeat the two-guest acceptance flow. Verify persistence after replacing/restarting the API container.

No AWS resources have been created by this runbook. Confirm account access, region, CPU/RAM, networking and monthly cost before creating resources. Amplify's bundled managed backend does not automatically include hosting an arbitrary Spring Boot server.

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

Flutter's `flutter run -d edge` window is a development server. Deployment uses the static release files produced by `flutter build web`; no Node.js frontend rewrite is needed. Node.js is used below only for the small packaging helper and Vercel CLI.

From `app`, with Flutter 3.41.5 and a current Node.js LTS installation:

```powershell
flutter pub get
flutter analyze
flutter test
$apiUrl="https://YOUR_API_DOMAIN/api"
node tool/prepare-web-release.cjs validate-api $apiUrl
flutter build web --release --no-web-resources-cdn --dart-define="API_BASE_URL=$apiUrl"
node tool/prepare-web-release.cjs package
```

Check each command succeeds before continuing. The validator requires HTTPS and a path of exactly `/api`, without a trailing slash or query. A public website cannot use your computer's `localhost:8080` as its shared backend. Never put provider or database credentials in a dart-define: all browser configuration is public. Changing a Vercel runtime environment variable does not modify an already compiled Flutter API URL; rebuild it.

For an offline preview, omit the dart-define in the build command, then run the packaging step. Local-only activity remains available, while real shared crews and AI need a reachable backend.

To review the actual release locally, serve the folder rather than double-clicking index.html:

```powershell
python -m http.server 5300 --directory build/web
```

Open http://localhost:5300. Stop any Flutter server using that port first. A connected build still needs its configured API running and CORS allowing this origin.

## 5. Vercel preview deployment

Use **one dedicated Vercel project for the compiled static folder**. The packaging step writes `build/web/vercel.json` with output directory `.`, empty install/build commands, SPA fallback, revalidation headers and basic security headers. It preserves the source configuration in `app/vercel.json`, which instead refers to the app-root output `build/web`. Do not interchange those two configurations. The preview uses revalidation for all files so fixed-name JavaScript, including voice.js, does not stay stale after updates; more aggressive caching needs versioned asset names.

From `app`, after a successful release build and packaging:

```powershell
npx vercel login
npx vercel deploy build/web
```

During setup, choose the intended account/project, **Other** framework and the supplied static configuration; do not configure a Flutter source build in this static-folder project. Subsequent deploys should link to the same project. Vercel may treat the first deployment of a new project as production; it is still the app's review preview. Do not add `--prod` for later review deployments unless you intend to move the production alias. Do not use `--prebuilt`: this is a Flutter output folder, not Vercel's `.vercel/output` format.

The generated `vercel.app` URL is sufficient for the assignment. Ensure deployment protection allows the recruiter to open the link without signing in. Public HTTPS supports microphone permission; permission and provider access still need a real-browser test. No Vercel login or deployment has been performed for you.

### Build in GitHub Actions instead

The **Verify app and API** workflow pins Flutter 3.41.5. On push it uses the public repository variable `API_BASE_URL` when configured; without it, the release is offline. For a specific connected release, open Actions → Verify app and API → Run workflow, choose `main`, and enter the public HTTPS API URL in `api_base_url`. Blank input falls back to the repository variable, or offline if neither is set. This input is public build configuration, not a place for secrets.

Only use an artifact from an entirely successful run. Download and extract `reptogether-web`: the static Vercel config is already included. Open a terminal in the extracted directory containing index.html and run `npx vercel deploy .`. The separate `reptogether-design-review` artifact contains actual Flutter test captures for review; it is not a substitute for a browser/device pass. The workflow builds and packages; it does not deploy to Vercel or create AWS resources.

Keep a stable frontend origin for the final demonstration. Guest access is browser-local and origin-specific; opening a different preview hostname does not carry that guest identity across. Add each intended frontend origin exactly to backend `ALLOWED_ORIGINS` and restart/redeploy the API. Crew invitation query strings (`?crew=CODE`) must survive routing.

## 6. Final public check

Open the public URL in an incognito browser. Complete onboarding without login. Log a move, add a reflection, reload and verify it. Invite a second guest and verify shared credits. Check deletion, no data leakage between sessions, a narrow viewport, desktop phone frame and mobile Safari where available. Stop/restart the backend and verify persistence. Label sample data. Record the frontend URL, API URL, release SHA and passing checks.

## 7. Rollback and submission

Keep the previous frontend deployment and backend image available. Revert code by redeploying the previous tested version; handle database changes using forward migrations/restores based on a documented backup. Never blindly roll back a database while newer code still writes to it.

Create the source ZIP from the same release commit as the public app. Add README, the ≤3-minute demo, a one-page user/decisions/next-improvements note and actual AI notes. Share the requested folder as Viewer and check all links from a signed-out session before the guide's deadline.

## Official deployment references (checked 25 December 2026)

- Flutter release bundle and local release serving: https://docs.flutter.dev/deployment/web
- Flutter browser development: https://docs.flutter.dev/platform-integration/web/building
- Vercel CLI deployment: https://vercel.com/docs/cli/deploying-from-cli
- Vercel static configuration: https://vercel.com/docs/project-configuration/vercel-json
- Vercel build/output configuration: https://vercel.com/docs/builds/configure-a-build
- AWS App Runner availability: https://docs.aws.amazon.com/apprunner/latest/dg/apprunner-availability-change.html
- AWS ECS Express Mode and underlying charges: https://docs.aws.amazon.com/AmazonECS/latest/developerguide/express-service-overview.html

## 8. Automatic releases from main

The verification workflow now contains optional deployment jobs. They are **off unless enabled explicitly**. No hosting account, database or public service is created by merely pushing this code.

After a main push:

1. Flutter analysis/tests and API/PostgreSQL tests run.
2. If AWS deployment is enabled, the tested API container is built, tagged by commit, pushed to an existing ECR repository and deployed to an **existing ECS Express Mode service** by immutable digest.
3. The update preserves the current container environment, secret references, logging and command. It requires port 8080 and a PostgreSQL DB_URL configuration, waits for deployment monitoring, and checks that the expected digest is the sole active configuration.
4. The public `/api/health` endpoint and exact frontend-origin CORS preflight are checked. Health is liveness; the full persistence/user flow still needs acceptance.
5. If Vercel deployment is enabled, the workflow downloads the exact web artifact built by that run and publishes it to the existing stable Vercel project. It will not publish after a failed API rollout. When AWS auto-deploy is deliberately disabled, Vercel can still publish against an already running API after the same health/CORS checks.

Main runs are serialized. PRs and manual verification runs do not deploy. Set both enable flags only after a first manual acceptance and the budget/identity/network configuration have been confirmed. Avoid also enabling a separate Vercel Git source-build pipeline: choose this artifact-based route so there is one release owner.

### One-time account and infrastructure setup

- Choose an AWS Region and monthly budget first. ECS/Fargate, load balancers, RDS, networking and logs can incur ongoing charges. This is not an Amplify free-tier bundle.
- Create a dedicated RDS PostgreSQL database with private access, backups and TLS, plus the task security group and suitable outbound HTTPS for AI providers.
- Create a private ECR repository. Its console **View push commands** provides the account/Region-specific Docker login, tag and push commands. Build from `backend` using the checked-in Dockerfile and publish the first tested image.
- Create the ECS Express Mode service from that image with port 8080, `/api/health`, correct architecture (the workflow builds Linux x86_64), PostgreSQL/server environment and secret references. Wait for healthy tasks and test its public HTTPS URL. Do not use H2 on a replaceable container.
- Create a dedicated Vercel project for the static-folder deployment, not a source Flutter build. Link it locally from the packaged folder using `vercel link`; `.vercel/project.json` supplies orgId/projectId. Store the token/IDs in GitHub secrets below. Set its Root Directory to the uploaded static folder's root and use the packaged configuration.
- Choose a stable frontend hostname and set that exact origin in backend ALLOWED_ORIGINS. Production browser storage is origin-specific.
- Create an AWS IAM role for GitHub OIDC, restricted to this repository's `refs/heads/main` and audience `sts.amazonaws.com`. No long-lived AWS access key is needed in GitHub. Scope permissions to this ECR repository and ECS service, with the required describe/monitor and task-role pass permissions. Do not grant AdministratorAccess merely to make CI pass; use AWS/IAM policy review for the actual resource ARNs.

### GitHub repository configuration

Set these under Settings → Secrets and variables → Actions. Enable flags are repository variables, not secrets.

| Kind | Name | Value |
| --- | --- | --- |
| Variable | API_BASE_URL | Public HTTPS API ending exactly in /api |
| Variable | FRONTEND_ORIGIN | Stable frontend HTTPS origin, no trailing slash |
| Variable | DEPLOY_VERCEL_ENABLED | true only after Vercel project/secrets are ready |
| Secret | VERCEL_TOKEN | Vercel deployment token with intended project/team access |
| Secret | VERCEL_ORG_ID | orgId from the linked project |
| Secret | VERCEL_PROJECT_ID | projectId from the linked project |
| Variable | DEPLOY_AWS_ENABLED | true only after AWS service/OIDC are ready |
| Variable | AWS_REGION | Chosen standard AWS Region, such as ap-south-1 |
| Variable | AWS_DEPLOY_ROLE_ARN | GitHub OIDC deployment role ARN |
| Variable | ECR_REPOSITORY | Existing ECR repository name |
| Variable | ECS_SERVICE_ARN | Existing Express Mode service ARN |

Database/provider secrets stay in AWS runtime secret configuration. They do not belong in Flutter, API_BASE_URL or the public repository variables. AWS and Vercel credentials should be entered in their consoles/GitHub settings, not pasted in chat. The workflow uses a pinned AWS CLI; Vercel CLI currently tracks the official latest release and can be pinned after the first account-backed deployment is accepted.

### Release validation and recovery

Set the flags, then push a reviewed main commit. Observe both deployment jobs through successful completion. Downloaded artifacts and passing unit tests alone do not prove a public deployment. Verify the stable site without a Vercel login, guest creation/reload, two-guest sharing, profile photos and real companion calls. Keep the previous frontend deployment and API digest for recovery. Reverting an image does not reverse a Flyway migration; schema changes must remain backward-compatible or use a deliberate restore/forward-fix plan.

The deployment guard tests run entirely against fixtures, including refusal of an ephemeral database, wrong service, mutable image, rollback image and incorrect CORS. They make no AWS/provider request. The live deployment branches cannot be certified before account setup; they remain disabled by default.

Amplify clarification: its managed PostgreSQL/auth/data API is useful for an app designed around that platform. Our Java guest ownership, crew rules and AI routes still need compute. Moving those into Amplify-generated data APIs/functions is a separate migration. Direct Amplify PostgreSQL access also requires IAM token/pool lifecycle work; do not replace DB_PASSWORD with a one-off token and assume it will keep working.
