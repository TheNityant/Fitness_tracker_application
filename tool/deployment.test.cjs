'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {origin, assertLambdaRelease, verifyApi} = require('./deployment.cjs');
const image = '123456789012.dkr.ecr.ap-south-1.amazonaws.com/reptogether@sha256:' + 'a'.repeat(64);
test('Lambda release requires active state, successful update and exact immutable image', () => {
  const data = {Configuration: {PackageType: 'Image', State: 'Active', LastUpdateStatus: 'Successful'}, Code: {ResolvedImageUri: image}};
  assert.doesNotThrow(() => assertLambdaRelease(data, image));
  for (const changed of [
    {...data, Code: {ResolvedImageUri: 'old-image'}},
    {...data, Configuration: {...data.Configuration, LastUpdateStatus: 'Failed'}},
    {...data, Configuration: {...data.Configuration, State: 'Pending'}},
  ]) assert.throws(() => assertLambdaRelease(changed, image));
});
test('public API check requires expected health and exact frontend CORS', async () => {
  const calls = [];
  const fixture = async (url, options) => {
    calls.push({url, options});
    return (url.endsWith('/health') || url.endsWith('/ready')) ? {ok: true, json: async () => ({status: 'ok', app: 'RepTogether'})} : {
      ok: true, headers: new Headers({'Access-Control-Allow-Origin': 'https://rep.example', 'Access-Control-Allow-Methods': 'GET,POST', 'Access-Control-Allow-Headers': 'Authorization,Content-Type'}),
    };
  };
  await verifyApi('https://api.example/api', 'https://rep.example', fixture);
  assert.equal(calls[2].options.method, 'OPTIONS');
  await assert.rejects(() => verifyApi('https://api.example/api', 'https://wrong.example', fixture));
  await assert.rejects(() => verifyApi('', 'https://rep.example', fixture));
  await assert.rejects(() => verifyApi('https://api.example/api', 'https://rep.example', async () => ({ok: false})));
  assert.throws(() => origin('https://rep.example/path'));
});
