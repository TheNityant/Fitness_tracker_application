'use strict';
// Synthetic HTTP acceptance against an explicitly supplied API; no provider calls.
const assert = require('node:assert/strict');
async function smoke(base) {
  let token;
  async function request(method, path, data) {
    const response = await fetch(base + path, {method, signal: AbortSignal.timeout(15000), headers: {
      'Content-Type': 'application/json', ...(token ? {Authorization: `Bearer ${token}`} : {}),
    }, ...(data ? {body: JSON.stringify(data)} : {})});
    if (!response.ok) throw new Error(`Smoke request failed: ${method} ${path} (${response.status})`);
    const body = await response.text();return body ? JSON.parse(body) : null;
  }
  try {
    assert.equal((await request('GET', '/ready')).status, 'ok');
    token = (await request('POST', '/guests', {name: 'CI preview guest', goal: 2, minutes: 10, kind: 'Walk', zone: 'UTC'})).token;
    const data = {clientId: 'ci-smoke-session', kind: 'Walk', minutes: 10, localDate: new Date().toISOString().slice(0, 10), reflection: 'CI private reflection', source: 'manual'};
    const first = await request('POST', '/activities', data);
    assert.equal((await request('POST', '/activities', data)).id, first.id);
    const crew = await request('POST', '/crew', {name: 'CI temporary crew'});
    assert.equal(crew.canDelete, true);assert.equal(crew.credit, 1);
    assert.ok(!JSON.stringify(crew).includes('CI private reflection'));
    await request('DELETE', '/crew/all');
    assert.equal((await request('GET', '/activities')).length, 1);
  } finally {if (token) await request('DELETE', '/me');}
}
if (require.main === module) smoke(process.argv[2]).then(() => console.log('Synthetic HTTP smoke passed; guest data removed.')).catch(e => {console.error(e.message);process.exitCode = 1;});
module.exports = {smoke};
