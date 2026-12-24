const {test}=require('node:test');
const assert=require('node:assert/strict');
const {encodePCM,decodePCM,historyPacket}=require('../web/voice.js');
test('PCM encoder clamps amplitudes and uses little endian signed samples',()=>{
  const result=decodePCM(encodePCM(new Float32Array([-2,-1,0,.5,1,2]),16000));
  assert.equal(result.length,6);assert.equal(result[0],-1);assert.equal(result[2],0);assert.ok(Math.abs(result[3]-.5)<.001);assert.ok(result[5]<=1&&result[5]>.99);
});
test('microphone frames are converted from the context sample rate to 16kHz',()=>{
  const result=decodePCM(encodePCM(new Float32Array(480).fill(.25),48000));
  assert.equal(result.length,160);assert.ok(result.every(x=>Math.abs(x-.25)<.001));
});
test('saved conversation preserves user and model roles without generating a reply',()=>{
  const packet=historyPacket([{role:'user',content:'I walked today'},{role:'assistant',content:'How did that feel?'}]);
  assert.equal(packet.clientContent.turnComplete,false);assert.deepEqual(packet.clientContent.turns.map(x=>x.role),['user','model']);assert.equal(packet.clientContent.turns[0].parts[0].text,'I walked today');
});
test('invalid odd-length audio is rejected',()=>assert.throws(()=>decodePCM(btoa('x')),/Invalid PCM/));
