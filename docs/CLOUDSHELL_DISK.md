# CloudShell disk recovery: build in GitHub Actions

No larger Lambda memory setting solves a CloudShell build disk error. Do not repeat the local Docker build. The new manual workflow publishes the image and runs migrations on an Ubuntu GitHub runner; CloudShell only deploys the template using its own AWS session. No downloaded image is loaded into CloudShell.

## One-time setup in CloudShell

Pull main, remain in repository root, and keep the earlier DB_URL, FRONTEND_ORIGIN, BACKEND_SECRET_ARN and AMPLIFY_BACKEND_BRANCH_ARN shell values. Use Sydney for both AWS_REGION and AWS_DEFAULT_REGION.

```bash
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
CREATE_PROVIDER=false
if ! aws iam get-open-id-connect-provider --open-id-connect-provider-arn "arn:aws:iam::$ACCOUNT:oidc-provider/token.actions.githubusercontent.com" >/dev/null 2>&1; then CREATE_PROVIDER=true; fi
aws cloudformation deploy --template-file infra/image-publisher.yaml --stack-name reptogether-image-publisher --capabilities CAPABILITY_NAMED_IAM --parameter-overrides "CreateProvider=$CREATE_PROVIDER" "BranchArn=$AMPLIFY_BACKEND_BRANCH_ARN"
aws cloudformation describe-stacks --stack-name reptogether-image-publisher --query 'Stacks[0].Outputs' --output table
```

Review the IAM template before deploying. It trusts only this fitness repository main branch (legacy and immutable ID subject formats), can publish only to reptogether-api in this Region/account and can migrate only the specified Amplify branch. It cannot deploy Lambda or read the Nebius secret. No static AWS keys go in GitHub. If provider lookup fails with AccessDenied, stop rather than treating it as missing. Existing provider must allow audience sts.amazonaws.com. The ECR repository must already exist (the earlier local release script creates it before building); if absent create reptogether-api in ECR first.

## Repository variables

GitHub repository Settings > Secrets and variables > Actions > Variables: add AWS_IMAGE_PUBLISH_ROLE_ARN from stack RoleArn, AMPLIFY_BACKEND_BRANCH_ARN from Amplify, AMPLIFY_DATABASE_JDBC_URL from the existing DB_URL (no password). These are not frontend environment variables. Keep DEPLOY_AWS_ENABLED false/unset until a separately authorized automatic deployment role is configured; this image-only role cannot serve as that deploy role.

## Publish and migrate

Actions > Publish Lambda image and migrate Amplify > Run workflow > main. Check ordinary Verify app and API for the same commit as well. The publishing workflow runs Maven tests through Docker (the PostgreSQL smoke is covered separately by Verify), uploads the image and migrates using temporary OIDC credentials. It makes no AI inference calls. Wait for success; failed migrations must not be bypassed.

Copy the export RELEASE_IMAGE command from the successful workflow Summary. Run it in CloudShell, then:

```bash
bash tool/amplify-release.sh
```

With RELEASE_IMAGE set, the release script skips all local Docker work and migrations (already run by the successful publisher). It deploys SAM and prints FunctionName and ApiBaseUrl. Use only the exact digest from the successful run for this same DB/branch and reviewed commit. Never set RELEASE_IMAGE to bypass a failed migration. Then follow AMPLIFY.md to set frontend API_BASE_URL, rebuild and run live acceptance. A public AWS-backed deployment is unverified until those steps succeed.
