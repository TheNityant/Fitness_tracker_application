'use strict';
const fs = require('node:fs');
const {validateApi} = require('../app/tool/prepare-web-release.cjs');

function origin(value) {
  const url = new URL(value);
  if (url.protocol !== 'https:' || value !== url.origin) throw new Error('FRONTEND_ORIGIN must be an exact HTTPS origin without a trailing slash.');
  return value;
}
function configuration(snapshot) {
  const service = snapshot.service;
  if (service?.status?.statusCode !== 'ACTIVE' || service.activeConfigurations?.length !== 1) {
    throw new Error('Expected one active ECS Express configuration; finish or investigate the current rollout first.');
  }
  return service.activeConfigurations[0];
}
function expressUpdate(snapshot, image, serviceArn) {
  if (!/^\d{12}\.dkr\.ecr\.[a-z0-9-]+\.amazonaws\.com\/[^\s]+@sha256:[a-f0-9]{64}$/.test(image)) {
    throw new Error('Deploy an immutable private ECR image digest.');
  }
  if (snapshot.service?.serviceArn !== serviceArn) throw new Error('ECS service identity mismatch.');
  const current = configuration(snapshot).primaryContainer;
  if (current?.containerPort !== 8080) throw new Error('The API container must listen on port 8080.');
  const db = current.environment?.find(x => x.name === 'DB_URL')?.value;
  const secretDb = current.secrets?.some(x => x.name === 'DB_URL');
  if (!(typeof db === 'string' && db.startsWith('jdbc:postgresql://')) && !secretDb) {
    throw new Error('Configure persistent PostgreSQL before deploying; local H2 is not suitable for replaceable tasks.');
  }
  // Preserve runtime variables, secret references, command and logging settings.
  return {serviceArn, primaryContainer: {...current, image}};
}
function assertExpressRelease(snapshot, image) {
  if (configuration(snapshot).primaryContainer?.image !== image) {
    throw new Error('The expected image is not the sole active configuration; deployment may have rolled back.');
  }
}
async function verifyApi(api, frontend, fetcher = fetch) {
  validateApi(api);
  if (!api) throw new Error('A connected deployment requires API_BASE_URL.');
  origin(frontend);
  const health = await fetcher(api + '/health', {signal: AbortSignal.timeout(15000), redirect: 'error'});
  if (!health.ok) throw new Error('Public API health request failed.');
  const data = await health.json();
  if (data.status !== 'ok' || data.app !== 'RepTogether') throw new Error('Public endpoint is not the expected RepTogether API.');
  const preflight = await fetcher(api + '/me', {
    method: 'OPTIONS', redirect: 'error', signal: AbortSignal.timeout(15000),
    headers: {Origin: frontend, 'Access-Control-Request-Method': 'GET', 'Access-Control-Request-Headers': 'authorization'},
  });
  if (!preflight.ok || preflight.headers.get('access-control-allow-origin') !== frontend ||
      !preflight.headers.get('access-control-allow-methods')?.split(',').some(x => x.trim().toUpperCase() === 'GET') ||
      !preflight.headers.get('access-control-allow-headers')?.split(',').some(x => x.trim().toLowerCase() === 'authorization')) {
    throw new Error('Public API CORS does not allow this frontend and Authorization header.');
  }
}
if (require.main === module) {
  (async () => {
    const [mode, ...args] = process.argv.slice(2);
    if (mode === 'api') await verifyApi(process.env.API_BASE_URL, process.env.FRONTEND_ORIGIN);
    else if (mode === 'express-update') {
      const [input, image, arn, output] = args;
      fs.writeFileSync(output, JSON.stringify(expressUpdate(JSON.parse(fs.readFileSync(input)), image, arn)));
    } else if (mode === 'express-verify') {
      assertExpressRelease(JSON.parse(fs.readFileSync(args[0])), args[1]);
    } else throw new Error('Unknown deployment check.');
    console.log('Deployment check passed.');
  })().catch(error => { console.error(error.message); process.exitCode = 1; });
}
module.exports = {origin, expressUpdate, assertExpressRelease, verifyApi};
