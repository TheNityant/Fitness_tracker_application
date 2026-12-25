'use strict';
const fs = require('node:fs');
const {validateApi} = require('../app/tool/prepare-web-release.cjs');

function origin(value) {
  const url = new URL(value);
  if (url.protocol !== 'https:' || value !== url.origin) throw new Error('FRONTEND_ORIGIN must be an exact HTTPS origin without a trailing slash.');
  return value;
}
function assertLambdaRelease(data, image) {
  if (data.Configuration?.PackageType !== 'Image' || data.Configuration?.State !== 'Active' ||
      data.Configuration?.LastUpdateStatus !== 'Successful' || data.Code?.ResolvedImageUri !== image) {
    throw new Error('Lambda is not active on the expected successfully updated image digest.');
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
  const ready = await fetcher(api + '/ready', {signal: AbortSignal.timeout(15000), redirect: 'error'});
  if (!ready.ok || (await ready.json()).status !== 'ok') throw new Error('Public database readiness check failed.');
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
    else if (mode === 'lambda-verify') {
      assertLambdaRelease(JSON.parse(fs.readFileSync(args[0])), args[1]);
    } else throw new Error('Unknown deployment check.');
    console.log('Deployment check passed.');
  })().catch(error => { console.error(error.message); process.exitCode = 1; });
}
module.exports = {origin, assertLambdaRelease, verifyApi};
