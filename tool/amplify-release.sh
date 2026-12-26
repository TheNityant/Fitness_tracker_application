#!/usr/bin/env bash
# Run in AWS CloudShell after the Amplify site/database and Secrets Manager secret exist.
set -euo pipefail
set +x
: "${AWS_REGION:?Select the same Region as the Amplify backend}"
: "${AMPLIFY_BACKEND_BRANCH_ARN:?Set the production backend branch ARN}"
: "${DB_URL:?Set the PostgreSQL JDBC URL without credentials or query}"
: "${FRONTEND_ORIGIN:?Set the exact HTTPS Amplify website origin}"
: "${BACKEND_SECRET_ARN:?Set the JSON secret ARN containing NEBIUS_API_KEY}"
command -v sam >/dev/null
if [[ -z "${RELEASE_IMAGE:-}" ]]; then
command -v docker >/dev/null
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REPOSITORY=reptogether-api
REGISTRY="$ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com"
TAG=$(git rev-parse HEAD)
aws ecr describe-repositories --repository-names "$REPOSITORY" >/dev/null 2>&1 || aws ecr create-repository --repository-name "$REPOSITORY" --image-scanning-configuration scanOnPush=true >/dev/null
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRY"
docker buildx build --platform linux/amd64 --provenance=false --sbom=false --load -f backend/Dockerfile.lambda -t "$REGISTRY/$REPOSITORY:$TAG" backend
docker push "$REGISTRY/$REPOSITORY:$TAG"
DIGEST=$(aws ecr describe-images --repository-name "$REPOSITORY" --image-ids "imageTag=$TAG" --query 'imageDetails[0].imageDigest' --output text)
export RELEASE_IMAGE="$REGISTRY/$REPOSITORY@$DIGEST"
# Export credentials only into the migration child process; never to terminal or files.
python3 - <<'PYTHON'
import json,os,subprocess
record=json.loads(subprocess.check_output(['aws','configure','export-credentials','--format','process'],text=True))
env=os.environ.copy()
for key,field in [('AWS_ACCESS_KEY_ID','AccessKeyId'),('AWS_SECRET_ACCESS_KEY','SecretAccessKey'),('AWS_SESSION_TOKEN','SessionToken')]:
    env[key]=record.get(field,'')
args=['docker','run','--rm','--network','host','--entrypoint','java']
for key in ['AWS_REGION','AWS_ACCESS_KEY_ID','AWS_SECRET_ACCESS_KEY','AWS_SESSION_TOKEN','DB_URL','AMPLIFY_BACKEND_BRANCH_ARN']:
    args += ['-e',key]
args += ['-e','SPRING_PROFILES_ACTIVE=amplify',os.environ['RELEASE_IMAGE'],'-jar','/app/app.jar','--migrate-only']
subprocess.run(args,env=env,check=True)
PYTHON
else
  echo 'Using the image published and migrated by GitHub Actions; no local Docker build or image pull.'
fi
sam deploy --template-file infra/lambda-amplify.yaml --stack-name reptogether-api \
  --capabilities CAPABILITY_IAM --resolve-s3 --no-fail-on-empty-changeset \
  --image-repository "${RELEASE_IMAGE%@*}" \
  --parameter-overrides "ApiImageUri=$RELEASE_IMAGE" "BackendSecretArn=$BACKEND_SECRET_ARN" \
  "AmplifyBranchArn=$AMPLIFY_BACKEND_BRANCH_ARN" "DatabaseJdbcUrl=$DB_URL" "FrontendOrigin=$FRONTEND_ORIGIN" "AssemblySpeechSecretArn=${ASSEMBLY_SPEECH_SECRET_ARN:-}"
aws cloudformation describe-stacks --stack-name reptogether-api --query 'Stacks[0].Outputs' --output table
