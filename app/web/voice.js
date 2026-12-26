/* RepTogether: Gemini speech transport. No provider keys are stored here. */
(() => {
  'use strict';
  let audio = null, session = null, preparedStream = null, preparation = 0;
  const endpoint = 'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContentConstrained';
  function encodePCM(samples, rate) {
    const count = Math.max(1, Math.floor(samples.length * 16000 / rate));
    const bytes = new Uint8Array(count * 2), view = new DataView(bytes.buffer);
    for (let i = 0; i < count; i++) {
      const start = i * rate / 16000, end = Math.min(samples.length, (i + 1) * rate / 16000);
      let sum = 0, weight = 0;
      for (let j = Math.floor(start); j < Math.ceil(end); j++) {
        const w = Math.max(0, Math.min(end, j + 1) - Math.max(start, j));
        sum += (samples[j] || 0) * w; weight += w;
      }
      const value = Math.max(-1, Math.min(1, sum / (weight || 1)));
      view.setInt16(i * 2, Math.round(value * (value < 0 ? 32768 : 32767)), true);
    }
    let binary = ''; for (const byte of bytes) binary += String.fromCharCode(byte);
    return btoa(binary);
  }
  function decodePCM(value) {
    const bytes = Uint8Array.from(atob(value), ch => ch.charCodeAt(0));
    if (bytes.length % 2 !== 0) throw new Error('Invalid PCM length');
    const view = new DataView(bytes.buffer), samples = new Float32Array(bytes.length / 2);
    for (let i = 0; i < samples.length; i++) samples[i] = view.getInt16(i * 2, true) / 32768;
    return samples;
  }
  function historyPacket(history) {
    return {clientContent: {turns: history.map(m => ({role: m.role === 'assistant' ? 'model' : 'user', parts: [{text: m.content}]})), turnComplete: false}};
  }
  function emit(s, event) { if (session === s) s.callback(JSON.stringify(event)); }
  function clearPlayback(s) {
    for (const source of s.sources) { try {source.stop();} catch (_) { /* already ended */ } }
    s.sources.clear(); s.nextTime = s.audio.currentTime;
  }
  function stop() {
    preparation++; preparedStream?.getTracks().forEach(t=>t.stop()); preparedStream=null;
    globalThis.repAssemblyVoice?.stop();
    const old = session; session = null;
    if (old) {
      clearTimeout(old.timeout); clearTimeout(old.setupTimeout); clearPlayback(old);
      old.stream?.getTracks().forEach(t => t.stop());
      old.input?.disconnect(); old.worklet?.disconnect(); old.silent?.disconnect();
      if (old.socket.readyState < 2) old.socket.close(1000, 'User ended session');
      old.callback(JSON.stringify({type:'ended'}));
    }
    if (audio) { audio.close().catch(() => {}); audio = null; }
  }
  function prepare() {
    if (session) stop();
    if (!audio || audio.state === 'closed') audio = new (globalThis.AudioContext || globalThis.webkitAudioContext)();
    return audio.resume(); // Called directly from the user's button gesture.
  }
  async function prepareMicrophone() {
    if (!navigator.mediaDevices?.getUserMedia) throw new Error('Microphone requires HTTPS and a supported browser.');
    const attempt=++preparation;
    const stream=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true,autoGainControl:true},video:false});
    if(attempt!==preparation){stream.getTracks().forEach(t=>t.stop());return;}
    preparedStream?.getTracks().forEach(t=>t.stop()); preparedStream=stream;
  }
  function play(s, encoded) {
    const samples = decodePCM(encoded), buffer = s.audio.createBuffer(1, samples.length, 24000);
    buffer.copyToChannel(samples, 0);
    const source = s.audio.createBufferSource(); source.buffer = buffer; source.connect(s.audio.destination);
    source.onended = () => s.sources.delete(source); s.sources.add(source);
    const when = Math.max(s.audio.currentTime + .02, s.nextTime);
    source.start(when); s.nextTime = when + buffer.duration;
    emit(s, {type:'status', text:'Speaking'});
  }
  async function microphone(s) {
    if (!navigator.mediaDevices?.getUserMedia || !s.audio.audioWorklet) throw new Error('Live microphone needs a supported browser on HTTPS or localhost.');
    const stream = preparedStream || await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true,autoGainControl:true},video:false}); preparedStream=null;
    if (session !== s) {stream.getTracks().forEach(t=>t.stop()); return;}
    s.stream = stream;
    const workletSource = `class Capture extends AudioWorkletProcessor {constructor(){super();this.frames=new Float32Array(2048);this.used=0;}process(inputs){const input=inputs[0]?.[0];if(input){for(const sample of input){this.frames[this.used++]=sample;if(this.used===this.frames.length){this.port.postMessage(this.frames);this.frames=new Float32Array(2048);this.used=0;}}}return true;}}registerProcessor('rep-capture',Capture);`;
    const objectURL = URL.createObjectURL(new Blob([workletSource],{type:'text/javascript'}));
    try {await s.audio.audioWorklet.addModule(objectURL);} finally {URL.revokeObjectURL(objectURL);}
    if (session !== s) return;
    s.input=s.audio.createMediaStreamSource(stream);s.worklet=new AudioWorkletNode(s.audio,'rep-capture');s.silent=s.audio.createGain();s.silent.gain.value=0;
    s.worklet.port.onmessage=event=>{
      if(session===s && s.socket.readyState===WebSocket.OPEN) s.socket.send(JSON.stringify({realtimeInput:{audio:{data:encodePCM(event.data,s.audio.sampleRate),mimeType:'audio/pcm;rate=16000'}}}));
    };
    s.input.connect(s.worklet);s.worklet.connect(s.silent);s.silent.connect(s.audio.destination);
    emit(s,{type:'status',text:'Listening'});
  }
  async function start(json, callback) {
    const config=JSON.parse(json);
    if(config.transport === 'dictation') {const prepared=audio;audio=null;return globalThis.repAssemblyVoice.dictate(config,callback,prepared);}
    if(config.transport === 'assemblyai') {
      const prepared=audio; audio=null;
      const stream=preparedStream; preparedStream=null;
      return globalThis.repAssemblyVoice.start(config,callback,prepared,stream);
    }
    if (!audio || audio.state !== 'running') throw new Error('Tap again to enable audio playback.');
    if (session) throw new Error('End the active voice session first.');
    const s={audio,callback,sources:new Set(),nextTime:audio.currentTime,inputText:'',outputText:'',chain:Promise.resolve()};
    s.socket=new WebSocket(endpoint+'?access_token='+encodeURIComponent(config.token));session=s;
    const connected=new Promise((resolve,reject)=>{
      s.setupTimeout=setTimeout(()=>reject(new Error('Voice setup timed out.')),15000);
      s.socket.onopen=()=>s.socket.send(JSON.stringify({setup:config.setup}));
      s.socket.onmessage=event=>{
        s.chain=s.chain.then(async()=>{
          if(session!==s)return;
          const raw=typeof event.data==='string'?event.data:await event.data.text();const response=JSON.parse(raw);
          if(response.error)throw new Error('Gemini rejected this voice session. Check server model access.');
          if(response.setupComplete){
            clearTimeout(s.setupTimeout);
            if(config.history?.length)s.socket.send(JSON.stringify(historyPacket(config.history)));
            if(config.readText){s.socket.send(JSON.stringify({realtimeInput:{text:'Read the following reply aloud without adding commentary: '+config.readText}}));}
            else {await microphone(s);}
            s.timeout=setTimeout(()=>{emit(s,{type:'status',text:'Session ended after 5 minutes. Start again to continue with saved context.'});stop();},Math.min(config.maxSeconds||300,300)*1000);
            resolve();return;
          }
          if(response.goAway){emit(s,{type:'status',text:'Voice connection is ending. Restart to continue with saved context.'});stop();return;}
          const content=response.serverContent;if(!content)return;
          if(content.interrupted){clearPlayback(s);emit(s,{type:'status',text:'Listening'});}
          if(content.inputTranscription?.text)s.inputText+=content.inputTranscription.text;
          if(content.outputTranscription?.text)s.outputText+=content.outputTranscription.text;
          for(const part of content.modelTurn?.parts||[])if(part.inlineData?.data && part.inlineData.mimeType?.startsWith('audio/pcm'))play(s,part.inlineData.data);
          if(content.turnComplete){
            if(!config.readText && s.inputText.trim() && s.outputText.trim())emit(s,{type:'turn',question:s.inputText.trim(),answer:s.outputText.trim()});
            s.inputText='';s.outputText='';emit(s,{type:'status',text:config.readText?'Reading complete':'Listening'});
            if(config.readText)setTimeout(()=>{if(session===s)stop();},Math.max(0,(s.nextTime-s.audio.currentTime+.1)*1000));
          }
        }).catch(error=>{reject(error);emit(s,{type:'error',text:error.message||'Voice connection failed.'});stop();});
      };
      s.socket.onerror=()=>{const error=new Error('Voice could not connect. Check network and model access.');reject(error);emit(s,{type:'error',text:error.message});stop();};
      s.socket.onclose=()=>{reject(new Error('Voice connection closed before setup completed.'));if(session===s)stop();};
    });
    try {await connected;}catch(error){if(session===s)stop();throw error;}
  }
  const api={prepare,prepareMicrophone,start,stop};
  if(typeof window!=='undefined')window.repVoice=api;
  if(typeof module!=='undefined')module.exports={encodePCM,decodePCM,historyPacket};
})();
