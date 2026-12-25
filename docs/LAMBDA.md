# Submission deployment: Vercel + Lambda + Supabase

This route preserves the Flutter UI, Java 21 Spring Boot API, guest authorization and Nebius conversations. It requires Lambda packaging, a PostgreSQL deployment profile and release configuration; it is not a zero-change deployment. No AWS or Supabase resources have been created by these source changes.

- Vercel serves the compiled Flutter website.
- AWS Lambda runs the Java API container with AWS Lambda Web Adapter 1.1.0.
- A separate Supabase project stores PostgreSQL records in the private `fitness` schema.
- Nebius Token Factory serves `nvidia/Nemotron-3_5-Lightning` text. Gemini Live remains separately optional for voice.

Amplify is not required for this arrangement. Amplify can provide a database independently, but Supabase avoids its IAM-token database integration here. Choose nearby Regions (Mumbai when available in both accounts). Compare the actual plans/charges: neither this route nor a low concurrency setting guarantees zero cost.

## 1. Create the database first

Create a **new Supabase project dedicated to the fitness application**. Do not reuse Habit Tracker's project/database. Choose a strong database password and keep it in a password manager. Choose the Region closest to the eventual Lambda Region; do not guess the connection host from the Region.

Open the project's **Connect** dialog and copy its **Session pooler** connection details (port 5432). Use the exact host and username shown, usually `postgres.PROJECT_REF`. Convert the address to JDBC without embedding credentials:

```
jdbc:postgresql://YOUR_SESSION_POOLER_HOST:5432/postgres
```

The backend needs `DB_URL`, `DB_USER`, and the **database password**. It does not use a Supabase publishable/anon key. Flutter receives only the Java API URL, never database credentials.

Why session mode: existing JDBC queries use a persistent schema search path and migrations require session behavior. The deployment profile uses one connection per execution environment and the template reserves concurrency of two. This is a preview choice; monitor actual connection use, including idle old environments after releases. Transaction mode on port 6543 is another serverless option, but requires prepared-statement/session-state changes; do not silently swap it into this profile.

The `lambda` profile selects `fitness`, requires explicit PostgreSQL credentials, uses TLS hostname/certificate verification through the Java trust store, and disables automatic cold-start migrations. If certificate validation fails, inspect the certificate/CA configuration instead of disabling verification publicly. `DB_SSL_MODE=disable` is used only with the disposable PostgreSQL CI service.

## 2. Apply the schema once before first deployment

Use a Java 21 terminal and the tested JAR (from the successful `reptogether-api-jar` Actions artifact, or package locally before configuring production environment variables). Set DB_URL, DB_USER and DB_PASSWORD in that terminal, then:

```powershell
$env:SPRING_PROFILES_ACTIVE="lambda"
java -jar reptogether-1.0.0.jar --migrate-only
```

Use the actual JAR path if it is in `backend/target`. Migration-only mode runs Flyway without an HTTP server and exits. It temporarily permits two JDBC connections for Flyway metadata/locking; the deployed API pool remains one. The Lambda profile creates the private `fitness` schema. Then run [supabase-private.sql](../infra/supabase-private.sql) in this project's SQL editor, and verify `fitness` is **not** an exposed Data API schema. The SQL revokes access from Supabase API roles; Java enforces each guest's ownership. Existing local H2 records are not automatically copied to this new database.

Use a dedicated empty project: the original Java migration V3 predates schema isolation and inspects visible profile/activity constraints. It must not run beside unrelated tables with those names. Applied historical migrations were not rewritten.

## 3. Prepare AWS identity, secret and first image

Select the AWS Region, set a budget/alerts, and create a private ECR repository in that Region. Use Linux x86_64 images for this template. No VPC/NAT gateway is needed for this preview: the function connects over TLS to Supabase's public session pooler and HTTPS AI endpoints. If Supabase network restrictions are enabled, account for Lambda's outbound connectivity before restricting it.

Create an AWS Secrets Manager JSON secret containing:

```json
{
  "DB_URL": "jdbc:postgresql://YOUR_SESSION_POOLER_HOST:5432/postgres",
  "DB_USER": "YOUR_POOLER_USERNAME",
  "DB_PASSWORD": "YOUR_DATABASE_PASSWORD",
  "NEBIUS_API_KEY": "YOUR_TOKEN_FACTORY_KEY"
}
```

Use the same database details used for migration. These are placeholders, not usable credentials. Copy the secret ARN, not the values, into deployment parameters. CloudFormation resolves this secret into Lambda's encrypted environment during deployment; this is not runtime automatic secret rotation. Restrict access to function configuration and redeploy after rotating values. A separate optional JSON secret containing GEMINI_API_KEY enables the existing Gemini voice transport.

Create a GitHub OIDC role restricted to `TheNityant/Fitness_tracker_application` and `refs/heads/main`, audience `sts.amazonaws.com`. It needs scoped ECR push/read permissions and, for releases, Lambda update/get/wait permissions on the intended function. Provisioning the SAM stack needs separate CloudFormation/IAM/Secrets Manager permissions; do not give CI broad administrator access by default.

First-image alternatives:

- Build locally with `docker build --file backend/Dockerfile.lambda --tag YOUR_ECR_IMAGE backend` from the repository root, then use ECR's account/Region-specific push instructions. Copy the resulting digest URI.
- Or set AWS_REGION, AWS_DEPLOY_ROLE_ARN and ECR_REPOSITORY as GitHub repository variables. In Actions → Verify app and API → Run workflow on main, select **publish_lambda_image**. Both verification jobs must pass before it publishes an image. The run summary contains the immutable digest URI. This bootstrap mode does not create/update a Lambda function or deploy the website.

## 4. Create the Lambda stack

The checked-in [lambda.yaml](../infra/lambda.yaml) SAM template defines the function, URL and seven-day log retention. It uses 1024 MB by default, 60-second request timeout, two reserved concurrent executions, Java's writable `/tmp`, and the explicit PostgreSQL profile. The function must be in the same Region as its private ECR image.

With AWS SAM CLI configured for the intended account/Region, from the repository root:

```powershell
sam deploy --guided --template-file infra/lambda.yaml --stack-name reptogether-api --region YOUR_AWS_REGION --capabilities CAPABILITY_IAM
```

Enter the immutable ApiImageUri, BackendSecretArn and exact HTTPS FrontendOrigin parameters. GeminiVoiceSecretArn is optional. The image is already built: `sam build` is not required for this image-URI template. Review the change set before execution, including the intentionally public function URL. Lambda IAM auth is NONE because the app uses its own guest bearer tokens. Health/readiness and guest creation are public; private records still require the guest token. A function URL is not a substitute for rate limits, retention and budget controls.

The API handles CORS itself; the template does not add a second conflicting CORS layer. Check both stack outputs: FunctionName and ApiBaseUrl. `/api/ready` must return status ok against PostgreSQL. `/api/health` proves only that the Java process responds.

## 5. Connect Vercel and test

Build the frontend with the Lambda stack's **ApiBaseUrl** (`https://...lambda-url.REGION.on.aws/api`). Set the exact stable Vercel origin in ALLOWED_ORIGINS through the SAM parameter. Use the static packaging/deployment commands in LAUNCH.md. Ensure recruiter access does not require a Vercel sign-in.

Test onboarding, saving/reloading, two separate browser guests, crew invites/chat/deletion, profile photos and independent Milo/Sage contexts. Test real Nebius replies with the configured key. Microphone behavior remains a separate optional Gemini acceptance test. Cold starts can make the first request slower; measure actual latency and memory rather than promising instant responses.

## 6. Automatic main releases

After a successful first public acceptance, configure the GitHub repository:

| Kind | Name | Value |
| --- | --- | --- |
| Variable | AWS_REGION | Actual Lambda/ECR Region |
| Variable | AWS_DEPLOY_ROLE_ARN | Restricted GitHub OIDC role |
| Variable | ECR_REPOSITORY | Existing private repository name |
| Variable | LAMBDA_FUNCTION_NAME | FunctionName stack output |
| Variable | API_BASE_URL | ApiBaseUrl stack output |
| Variable | FRONTEND_ORIGIN | Exact stable Vercel HTTPS origin |
| Secret | MIGRATION_DB_URL | Session-pooler JDBC URL, no embedded password |
| Secret | MIGRATION_DB_USER | Pooler username |
| Secret | MIGRATION_DB_PASSWORD | Database password |
| Secret | VERCEL_TOKEN | Scoped Vercel deployment token |
| Secret | VERCEL_ORG_ID | Linked project orgId |
| Secret | VERCEL_PROJECT_ID | Linked project projectId |
| Variable | DEPLOY_AWS_ENABLED | true only after initial setup/acceptance |
| Variable | DEPLOY_VERCEL_ENABLED | true only after Vercel setup/acceptance |

A main push runs tests, validates SAM, applies migrations in an isolated CI PostgreSQL database, and smoke-tests the packaged Lambda-profile container. Enabled release jobs then publish the image, migrate the real schema once using the verified JAR/session connection, apply private-schema grants, update Lambda code, wait for activation and check the expected digest plus readiness/CORS. Only then is the same run's Flutter artifact deployed to Vercel. Failed migrations/API checks block frontend publication. PR/manual verification runs do not deploy services; the explicit manual image-bootstrap mode only publishes an image.

Lambda code updates preserve existing function environment settings. CloudFormation still records its last ApiImageUri parameter, so use the current release digest when later changing stack parameters; otherwise a stack update could restore an older image. Automatic code rollback is not configured: retain previous digests and restore deliberately if a new runtime fails. A code rollback does not undo database migrations; schema changes must remain backward compatible.

## Verification limits

CI checks ordinary PostgreSQL, not a real Supabase/Supavisor account or Lambda invocation service. The HTTP smoke runs the image as a normal Docker web server; it does not certify the adapter's AWS event/runtime handshake, cold starts or actual account permissions. SAM validation is static. No public deployment, paid inference or account-backed smoke is claimed until observed.

Official references checked 25 December 2026:

- https://github.com/aws/aws-lambda-web-adapter
- https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/sam-resource-function.html
- https://docs.aws.amazon.com/lambda/latest/dg/urls-auth.html
- https://supabase.com/docs/guides/database/connecting-to-postgres
- https://supabase.com/docs/guides/api/securing-your-api
