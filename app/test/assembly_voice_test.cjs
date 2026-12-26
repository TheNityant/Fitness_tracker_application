const {test}=require('node:test');
const assert=require('node:assert/strict');
const {pcm,splitText}=require('../web/assembly-voice.js');
test('AssemblyAI PCM is 16kHz signed little endian and clipped',()=>{
 const out=new DataView(pcm(new Float32Array(480).fill(2),48000));
 assert.equal(out.byteLength,320);assert.equal(out.getInt16(0,true),32767);
});
test('TTS chunks preserve Unicode and obey Generate length',()=>{
 const text='🌿'.repeat(4001);const parts=splitText(text);
 assert.equal(parts.join(''),text);assert.ok(parts.every(p=>Array.from(p).length<=1800));
});

test('speech persists replies, ignores duplicate final turns, and cleans up audio',async()=>{
 const vm=require('node:vm'),fs=require('node:fs');const sockets=[],events=[],requests=[];let stopped=0,closed=0;
 class Socket{constructor(url){this.url=url;this.readyState=1;this.sent=[];sockets.push(this);}send(value){this.sent.push(value);}close(){this.readyState=3;this.onclose?.();}message(value){this.onmessage({data:JSON.stringify(value)});}}
 const stream={getTracks:()=>[{stop:()=>stopped++}]};const node=()=>({connect(){},disconnect(){},gain:{value:1},port:{}});
 const audio={state:'running',sampleRate:48000,currentTime:0,destination:{},audioWorklet:{addModule:async()=>{}},createMediaStreamSource:node,createGain:node,close:async()=>closed++};
 const context={WebSocket:Socket,URLSearchParams,AbortController,crypto:require('node:crypto').webcrypto,Blob,URL,AudioWorkletNode:class{constructor(){return node();}},navigator:{mediaDevices:{getUserMedia:async()=>stream}},setTimeout,clearTimeout,setInterval,clearInterval,
 fetch:async(url,options)=>{const input=JSON.parse(options.body);requests.push(input);return{ok:true,json:async()=>({turns:[{id:input.id,answer:'A gentle walk is enough.'}]})};}};
 vm.runInNewContext(fs.readFileSync(require.resolve('../web/assembly-voice.js'),'utf8'),context);
 const api=context.repAssemblyVoice;
 const starting=api.start({ttsToken:'temporary',sttToken:'temporary',voiceId:'aai-kyla',replyUrl:'/api/companion',guestToken:'guest'},e=>events.push(JSON.parse(e)),audio);
 try{
  await new Promise(setImmediate);
  sockets[0].message({type:'Begin',configuration:{sample_rate:24000}});await new Promise(setImmediate);
  sockets[1].message({type:'Begin'});await starting;
  sockets[1].message({type:'Turn',transcript:'Help me move',end_of_turn:true,turn_order:0});await new Promise(setImmediate);
  assert.equal(requests.length,1);assert.ok(events.some(e=>e.type==='stored'));
  const before=sockets[0].sent.length;
  sockets[1].message({type:'Turn',transcript:'Help me move.',end_of_turn:true,turn_order:0});await new Promise(setImmediate);
  assert.equal(requests.length,1);assert.equal(sockets[0].sent.length,before,'duplicate formatted transcript must not cancel speech');
  sockets[1].message({type:'Turn',transcript:'Actually',end_of_turn:false,turn_order:1});
  assert.ok(sockets[0].sent.some(s=>JSON.parse(s).type==='Cancel'));
 }finally{api.stop();}
 assert.equal(stopped,1);assert.equal(closed,1);assert.ok(sockets.every(s=>s.readyState===3));
});

test('circle dictation emits draft text without making an AI reply request',async()=>{
 const vm=require('node:vm'),fs=require('node:fs');const sockets=[],events=[];let stopped=0,closed=0;
 class Socket{constructor(url){this.url=url;this.readyState=1;sockets.push(this);}send(){}close(){this.readyState=3;this.onclose?.();}message(value){this.onmessage({data:JSON.stringify(value)});}}
 const node=()=>({connect(){},disconnect(){},gain:{value:1},port:{}});
 const audio={state:'running',sampleRate:48000,currentTime:0,destination:{},audioWorklet:{addModule:async()=>{}},createMediaStreamSource:node,createGain:node,close:async()=>closed++};
 const context={WebSocket:Socket,URLSearchParams,Blob,URL,AudioWorkletNode:class{constructor(){return node();}},navigator:{mediaDevices:{getUserMedia:async()=>({getTracks:()=>[{stop:()=>stopped++}]})}},setTimeout,clearTimeout,setInterval,clearInterval,fetch:()=>{throw Error('Dictation must not call the LLM');}};
 vm.runInNewContext(fs.readFileSync(require.resolve('../web/assembly-voice.js'),'utf8'),context);
 const api=context.repAssemblyVoice;const starting=api.dictate({sttToken:'temporary'},e=>events.push(JSON.parse(e)),audio);
 try{await new Promise(setImmediate);assert.equal(sockets.length,1);assert.ok(sockets[0].url.startsWith('wss://streaming.assemblyai.com/'));
  sockets[0].message({type:'Begin'});await starting;
  sockets[0].message({type:'Turn',turn_order:0,transcript:'See you at six',end_of_turn:true});
  assert.ok(events.some(e=>e.type==='dictation'&&e.text==='See you at six'&&e.order===0));
 }finally{api.stop();}
 assert.equal(stopped,1);assert.equal(closed,1);
});
