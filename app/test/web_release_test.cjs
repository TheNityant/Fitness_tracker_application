'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {validateApi, packageWeb} = require('../tool/prepare-web-release.cjs');

test('public release accepts HTTPS API or explicit offline mode', () => {
  for (const value of ['', 'https://api.example.com/api', 'https://api.example.com:8443/api']) {
    assert.doesNotThrow(() => validateApi(value));
  }
  for (const value of ['http://localhost:8080/api', 'https://example.com',
    'https://example.com/api/', 'https://user:secret@example.com/api',
    'https://example.com/api?key=secret', 'https://example.com/api#x',
    'not a URL', ' https://example.com/api']) {
    assert.throws(() => validateApi(value));
  }
});

test('static folder deploy preserves SPA and cache rules without nested output path', t => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'reptogether-web-'));
  t.after(() => fs.rmSync(dir, {recursive: true, force: true}));
  const config = path.join(__dirname, '../vercel.json');
  assert.throws(() => packageWeb(dir, config));
  for (const file of ['index.html', 'flutter_bootstrap.js', 'main.dart.js', 'voice.js', 'assembly-voice.js', 'profile.js']) {
    fs.writeFileSync(path.join(dir, file), 'fixture');
  }
  packageWeb(dir, config);
  const result = JSON.parse(fs.readFileSync(path.join(dir, 'vercel.json')));
  assert.equal(result.outputDirectory, '.');
  assert.equal(result.buildCommand, '');
  assert.equal(result.installCommand, '');
  const source = JSON.parse(fs.readFileSync(config));
  assert.deepEqual(result.rewrites, source.rewrites);
  assert.deepEqual(result.headers, source.headers);
  assert.ok(result.headers.some(rule => rule.source === '/(.*)' && rule.headers.some(
    header => header.key === 'Cache-Control' && header.value === 'no-cache')));
});
