'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {origin, expressUpdate, assertExpressRelease, verifyApi} = require('./deployment.cjs');
const arn = 'arn:aws:ecs:ap-south-1:123456789012:service/default/reptogether';
const image = '123456789012.dkr.ecr.ap-south-1.amazonaws.com/reptogether@sha256:' + 'a'.repeat(64);
function snapshot() {
  return {service: {serviceArn: arn, status: {statusCode: 'ACTIVE'}, activeConfigurations: [{primaryContainer: {
    image: 'old', containerPort: 8080,
    environment: [{name: 'DB_URL', value: 'jdbc:postgresql://private.example/reptogether'}],
    secrets: [{name: 'DB_PASSWORD', valueFrom: 'arn:fixture:secret'}],
  }}]}};
}
test('Express update preserves runtime configuration and requires correct service and immutable image', () => {
  const s = snapshot(), update = expressUpdate(s, image, arn);
  assert.equal(update.primaryContainer.image, image);
  assert.deepEqual(update.primaryContainer.secrets, s.service.activeConfigurations[0].primaryContainer.secrets);
  assert.equal(s.service.activeConfigurations[0].primaryContainer.image, 'old');
  assert.throws(() => expressUpdate(s, image, 'different-service'));
  assert.throws(() => expressUpdate(s, image.replace(/@.*/, ':latest'), arn));
});
test('deployment rejects missing persistence, in-progress configurations and rollback to old image', () => {
  const s = snapshot();
  assert.throws(() => assertExpressRelease(s, image));
  s.service.activeConfigurations[0].primaryContainer.image = image;
  assert.doesNotThrow(() => assertExpressRelease(s, image));
  s.service.activeConfigurations.push(s.service.activeConfigurations[0]);
  assert.throws(() => expressUpdate(s, image, arn));
  const ephemeral = snapshot();ephemeral.service.activeConfigurations[0].primaryContainer.environment = [];
  assert.throws(() => expressUpdate(ephemeral, image, arn));
});
test('public API check requires expected health and exact frontend CORS', async () => {
  const calls = [];
  const fixture = async (url, options) => {
    calls.push({url, options});
    return url.endsWith('/health') ? {ok: true, json: async () => ({status: 'ok', app: 'RepTogether'})} : {
      ok: true, headers: new Headers({'Access-Control-Allow-Origin': 'https://rep.example', 'Access-Control-Allow-Methods': 'GET,POST', 'Access-Control-Allow-Headers': 'Authorization,Content-Type'}),
    };
  };
  await verifyApi('https://api.example/api', 'https://rep.example', fixture);
  assert.equal(calls[1].options.method, 'OPTIONS');
  await assert.rejects(() => verifyApi('https://api.example/api', 'https://wrong.example', fixture));
  await assert.rejects(() => verifyApi('', 'https://rep.example', fixture));
  await assert.rejects(() => verifyApi('https://api.example/api', 'https://rep.example', async () => ({ok: false})));
  assert.throws(() => origin('https://rep.example/path'));
});
