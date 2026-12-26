# Amplify + Java Lambda deployment

This is the all-AWS route for the fitness repository only. Initial Amplify hosting is an offline preview until API_BASE_URL is set. Existing local guest records do not migrate automatically. Keep Habit Tracker infrastructure separate.

## 1. Create Amplify from GitHub

Use Fitness_tracker_application, main, name reptogether, root ./, framework Other. Keep Add a database and authentication checked. Install: `bash tool/amplify-install.sh`; build: `bash tool/amplify-build.sh`; output: `app/build/web`. The committed amplify.jsonc supplies these values and SPA fallback. Leave environment variables empty for the initial offline preview. Create a new build role and review its permissions. Select the plan shown in your account; do not assume Lambda, ECR, Secrets Manager or logs are included in Amplify's allowance.

Wait for website and backend readiness. Record the exact website origin and actual backend Region. Use that Region for Lambda/ECR. CloudShell showing ap-southeast-2 does not prove the Amplify backend is there.

## 2. Read production connection metadata in CloudShell

Clone this repository and enter its root. If already cloned, pull main without discarding local changes. With current AWS CLI:

```bash
aws amplifygen3 backend info --app reptogether --env production --output json
aws amplifygen3 db connect --app reptogether --env production --print
```

Record BranchArn and the printed PostgreSQL host, port and database. Do not run/share `db token` output: it contains credentials. Set DB_URL as `jdbc:postgresql://HOST:PORT/DATABASE`, no query, user, or password. The application supplies user amplify_admin and verified TLS itself.

## 3. Store the AI secret

In Secrets Manager in the same Region, create an Other type of secret. Add key NEBIUS_API_KEY and your Nebius TokenFactory value. Name it reptogether/backend. Copy its ARN. Do not put this key in Amplify or GitHub source. Text uses nvidia/Nemotron-3_5-Lightning. Gemini voice remains optional and is off unless the separate GeminiVoiceSecretArn template parameter is supplied. For AssemblyAI speech, create the separate speech secret and follow [ASSEMBLY_VOICE.md](ASSEMBLY_VOICE.md); supply ASSEMBLY_SPEECH_SECRET_ARN when releasing the new image.

## 4. Deploy the API

CloudShell needs Docker and AWS SAM CLI. Check `docker --version` and `sam --version` first. If SAM is absent, follow the official AWS SAM CLI Linux installer; stop and resolve tooling before running the release script. IAM must allow ECR image publishing, CloudFormation/SAM deployment and passing the narrowly scoped function role; do not solve errors by granting unrestricted administrator access. The function role gets branch-specific Connect/GetBranch and Sign-In token creation. Tokens stay inside the process and are refreshed after 45 minutes; pool sessions retire after two minutes. Static DB passwords are not used.

Set these non-secret values using your real metadata:

```bash
export AWS_REGION=YOUR_BACKEND_REGION
export AMPLIFY_BACKEND_BRANCH_ARN='YOUR_BRANCH_ARN'
export DB_URL='jdbc:postgresql://YOUR_HOST:YOUR_PORT/YOUR_DATABASE'
export FRONTEND_ORIGIN='https://YOUR_AMPLIFY_HOST'
export BACKEND_SECRET_ARN='YOUR_SECRET_ARN'
bash tool/amplify-release.sh
```

The script builds/pushes the immutable image, runs Flyway once using temporary CLI credentials in a disposable container, and presents the SAM changeset. Review before execution. This creates a public function URL; Java guest tokens authorize private data. ReservedConcurrency defaults to zero as a template parameter, which omits the reservation and uses shared account concurrency. It does not configure a zero-concurrency function. Set a positive reservation only after checking available quota; the default is not a per-function cost cap. It does not configure a custom VPC/NAT gateway.

Migrations are owned by Flyway in private fitness schema, not copied into Amplify SQL migrations. This avoids running two migration systems against the same tables, and preserves the existing Java V3 migration. The backend bypasses database RLS through amplify_admin, so Java ownership checks remain essential. Do not expose fitness through the generated Data API. A dedicated Amplify database is required, because legacy V3 scans visible schemas for historical tables.

## 5. Connect Flutter and verify

Copy ApiBaseUrl from the stack outputs (ends /api). Check /api/health and /api/ready. Set API_BASE_URL to that value in the Amplify production environment, then redeploy the website. Set FRONTEND_ORIGIN and API_BASE_URL locally and run `node tool/deployment.cjs api` for readiness/CORS acceptance. Test guest persistence after reload, a crew invite between separate devices, and an opted-in Milo/Sage text reply. No live AWS or paid-provider success is claimed by offline CI.

## 6. Future pushes

Amplify's Git integration rebuilds Flutter on main. Java releases remain gated by the existing GitHub Actions verification workflow. To enable Lambda auto-release, configure GitHub OIDC with the fitness repository main branch only, and variables AWS_REGION, AWS_DEPLOY_ROLE_ARN, ECR_REPOSITORY=reptogether-api, LAMBDA_FUNCTION_NAME (stack output), FRONTEND_ORIGIN, API_BASE_URL, AWS_DATABASE_PROVIDER=amplify, AMPLIFY_DATABASE_JDBC_URL, AMPLIFY_BACKEND_BRANCH_ARN. Set DEPLOY_AWS_ENABLED=true only after initial deployment passes. Leave DEPLOY_VERCEL_ENABLED unset/false. No static AWS keys or database token are GitHub secrets.

Amplify's independent Git build can finish before the backend release. Keep API/schema changes backward compatible; this is not an atomic coordinated rollout. For submission, verify both deployments at the same commit before sharing the URL. An Amplify free-plan backend paused after seven unused days requires manual resume; check it before review.

## Verification boundary

CI verifies Java tests, PostgreSQL migrations, both SAM templates, the container's CLI executable and the packaged HTTP API. It does not have an AWS account, so Amplify token issuance, Region availability, IAM policies, managed database TLS, Lambda invocation/cold start and paid Nebius replies require live acceptance. The Flutter install/build scripts run in CI using the pinned SDK; installing that SDK on the actual Amplify build host is a deployment check.

Build-host ZIP support: amplify-install.sh uses native unzip when present, otherwise a Python 3 extraction helper that preserves executable SDK files. Detached HEAD is normal for the pinned Flutter release. Retry a failed initial build with the latest main commit after this fix.

Minimal ARM64 build hosts may also lack findutils. The bootstrap helper supplies only the two permission-normalization find operations used by pinned Flutter, with fixture tests. It checks remaining required shell commands before downloading the SDK. CI covers x86_64; actual Amplify ARM64 build acceptance remains required.

The build-host preflight also supplies which / which -a through Python when absent. A restricted-PATH fixture test removes native unzip, find and which simultaneously and runs the real preflight plus extraction, permission repair and executable lookup. This does not certify all ARM64 native libraries or a full Amplify deployment.
