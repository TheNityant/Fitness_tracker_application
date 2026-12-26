/* AssemblyAI audio transport. API keys never enter this module. */
(() => {
  'use strict';
  let active = null;
  function pcm(samples, rate) {
    const length=Math.floor(samples.length*16000/rate), buffer=new ArrayBuffer(length*2), view=new DataView(buffer);
    for(let i=0;i<length;i++) {
      const begin=i*rate/16000,end=Math.min(samples.length,(i+1)*rate/16000);let sum=0,weight=0;
      for(let j=Math.floor(begin);j<Math.ceil(end);j++){const w=Math.max(0,Math.min(end,j+1)-Math.max(begin,j));sum+=(samples[j]||0)*w;weight+=w;}
      const v=Math.max(-1,Math.min(1,sum/(weight||1)));view.setInt16(i*2,Math.round(v*(v<0?32768:32767)),true);
    }return buffer;
  }
  function splitText(text){return Array.from(text).reduce((parts,ch)=>{if(Array.from(parts[parts.length-1]).length>=1800)parts.push('');parts[parts.length-1]+=ch;return parts;},['']);}
  function emit(s,event){if(active===s)s.callback(JSON.stringify(event));}
  function silence(s){clearTimeout(s.playbackTimer);for(const node of s.sources){try{node.stop();}catch(_){} }s.sources.clear();s.next=s.audio.currentTime;}
  function stop(){const s=active;active=null;if(!s)return;s.generation++;clearTimeout(s.limit);clearInterval(s.alive);clearTimeout(s.playbackTimer);s.abort?.abort();silence(s);
    for(const socket of s.sockets){if(socket.readyState<2)socket.close(1000,'User ended call');}
    s.stream?.getTracks().forEach(t=>t.stop());s.input?.disconnect();s.worklet?.disconnect();s.mute?.disconnect();s.audio.close().catch(()=>{});s.callback(JSON.stringify({type:'ended'}));}
  function fail(s){if(active!==s)return;emit(s,{type:'error',text:'Speech connection failed. Saved text remains available; end the call and try again.'});stop();}
  function play(s,encoded){if(active!==s||s.cancelling)return;const raw=atob(encoded);if(raw.length%2)throw Error('Invalid PCM');const view=new DataView(Uint8Array.from(raw,c=>c.charCodeAt(0)).buffer);
    const buffer=s.audio.createBuffer(1,raw.length/2,s.rate),channel=buffer.getChannelData(0);for(let i=0;i<channel.length;i++)channel[i]=view.getInt16(i*2,true)/32768;
    const node=s.audio.createBufferSource();node.buffer=buffer;node.connect(s.audio.destination);s.sources.add(node);node.onended=()=>s.sources.delete(node);s.next=Math.max(s.next,s.audio.currentTime);node.start(s.next);s.next+=buffer.duration;}
  function cancel(s){s.generation++;silence(s);s.abort?.abort();if(s.speaking&&s.tts.readyState===1&&!s.cancelling){s.cancelling=true;s.tts.send(JSON.stringify({type:'Cancel'}));}s.speaking=false;}
  function speak(s,text){if(active!==s)return;s.speaking=true;emit(s,{type:'status',text:'Speaking'});for(const part of splitText(text))s.tts.send(JSON.stringify({type:'Generate',text:part}));s.tts.send(JSON.stringify({type:'Flush'}));}
  async function respond(s,text,turn){const generation=++s.generation;s.abort=new AbortController();const timer=setTimeout(()=>s.abort?.abort(),35000);emit(s,{type:'status',text:'Thinking'});
    try{const result=await fetch(s.config.replyUrl,{method:'POST',headers:{'Content-Type':'application/json',Authorization:'Bearer '+s.config.guestToken},body:JSON.stringify({id:s.id+'_'+turn,text}),signal:s.abort.signal});
      if(!result.ok)throw Error('Reply failed');const data=await result.json();if(active!==s)return;emit(s,{type:'stored',data});if(s.generation!==generation)return;
      const answer=(data.turns||[]).find(item=>item.id===s.id+'_'+turn)?.answer;if(!answer)throw Error('Missing reply');
      if(s.cancelling){s.waiting=answer;}else speak(s,answer);
    }catch(error){if(active===s&&s.generation===generation){emit(s,{type:'error',text:'Reply could not complete. Your conversation is retained. Check the text history before retrying.'});stop();}}
    finally{clearTimeout(timer);}
  }
  function connect(s,url,handler){return new Promise((resolve,reject)=>{const socket=new WebSocket(url);s.sockets.push(socket);socket.binaryType='arraybuffer';let begun=false;
    const timer=setTimeout(()=>{reject(Error('Speech setup timeout'));if(active===s)stop();},15000);
    socket.onmessage=event=>{if(active!==s)return;try{const message=JSON.parse(event.data);if(message.type==='Error')throw Error('Speech rejected');if(message.type==='Begin'){begun=true;clearTimeout(timer);resolve(message);}handler(message);}catch(error){clearTimeout(timer);reject(error);fail(s);}};
    socket.onerror=()=>{clearTimeout(timer);reject(Error('Speech unavailable'));fail(s);};socket.onclose=()=>{clearTimeout(timer);if(!begun)reject(Error('Speech closed'));if(active===s)fail(s);};
    if(url.startsWith('wss://tts.'))s.tts=socket;else s.stt=socket;
  });}
  async function start(config,callback,audio,preparedStream){stop();if(!audio||audio.state!=='running')throw Error('Enable audio first');
    const s={config,callback,audio,sockets:[],sources:new Set(),generation:0,next:audio.currentTime,rate:24000,speaking:false,cancelling:false,id:'speech_'+crypto.randomUUID().replaceAll('-',''),lastTurn:null};active=s;
    try{let stream;
      if(!config.readText){
        stream=preparedStream || await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true,autoGainControl:true},video:false});
        if(active!==s){stream.getTracks().forEach(t=>t.stop());return;}s.stream=stream;
      }
      const ttsParams=new URLSearchParams({token:config.ttsToken,voice_id:config.voiceId,language:'english',sample_rate:'24000',encoding:'pcm_s16le'});
      const begun=await connect(s,'wss://tts.us.assemblyai.com/v1/ws?'+ttsParams,message=>{
        if(message.type==='Audio')play(s,message.audio);
        if(message.type==='Cancelled'){s.cancelling=false;if(s.waiting){const answer=s.waiting;s.waiting=null;speak(s,answer);}}
        if(message.type==='FlushDone'&&!s.cancelling){s.playbackTimer=setTimeout(()=>{if(active!==s)return;s.speaking=false;if(config.readText)stop();else emit(s,{type:'status',text:'Listening'});},Math.max(0,(s.next-s.audio.currentTime)*1000));}
      });s.rate=begun.configuration?.sample_rate||24000;if(active!==s)return;
      s.limit=setTimeout(()=>{emit(s,{type:'status',text:'Five-minute call ended. Start again to continue.'});stop();},300000);
      s.alive=setInterval(()=>{if(active===s&&s.tts.readyState===1)s.tts.send(JSON.stringify({type:'KeepAlive'}));},30000);
      if(config.readText){speak(s,config.readText);return;}
      const params=new URLSearchParams({token:config.sttToken,speech_model:'assemblyai-stt-3-7-realtime-agent',encoding:'pcm_s16le',sample_rate:'16000'});
      await connect(s,'wss://streaming.assemblyai.com/v3/ws?'+params,message=>{
        if(message.type==='Turn'&&message.transcript?.trim()){
          if(s.lastTurn===message.turn_order)return;
          if(s.speaking||s.sources.size){cancel(s);emit(s,{type:'status',text:'Listening'});}
          if(message.end_of_turn && s.lastTurn!==message.turn_order){s.lastTurn=message.turn_order;cancel(s);respond(s,message.transcript.trim(),message.turn_order);}
        }
        if(message.type==='Termination')stop();
      });if(active!==s)return;
      const code=`class RepCapture extends AudioWorkletProcessor{constructor(){super();this.values=new Float32Array(8192);this.n=0;}process(inputs){for(const x of inputs[0]?.[0]||[]){this.values[this.n++]=x;if(this.n===this.values.length){this.port.postMessage(this.values);this.values=new Float32Array(8192);this.n=0;}}return true;}}registerProcessor('rep-assembly',RepCapture);`;
      const url=URL.createObjectURL(new Blob([code],{type:'text/javascript'}));try{await audio.audioWorklet.addModule(url);}finally{URL.revokeObjectURL(url);}if(active!==s)return;
      s.input=audio.createMediaStreamSource(stream);s.worklet=new AudioWorkletNode(audio,'rep-assembly');s.mute=audio.createGain();s.mute.gain.value=0;
      s.worklet.port.onmessage=event=>{if(active===s&&s.stt.readyState===1)s.stt.send(pcm(event.data,audio.sampleRate));};
      s.input.connect(s.worklet);s.worklet.connect(s.mute);s.mute.connect(audio.destination);emit(s,{type:'status',text:'Listening'});
    }catch(error){if(active===s)stop();throw error;}
  }
  async function dictate(config,callback,audio){
    stop();if(!audio||audio.state!=='running')throw Error('Enable audio first');
    const s={config,callback,audio,sockets:[],sources:new Set(),generation:0,next:audio.currentTime};active=s;
    try{
      const stream=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true},video:false});
      if(active!==s){stream.getTracks().forEach(t=>t.stop());return;}s.stream=stream;
      const params=new URLSearchParams({token:config.sttToken,speech_model:'assemblyai-stt-3-7-realtime-agent',encoding:'pcm_s16le',sample_rate:'16000'});
      await connect(s,'wss://streaming.assemblyai.com/v3/ws?'+params,message=>{
        if(message.type==='Turn'&&message.transcript?.trim())emit(s,{type:'dictation',order:message.turn_order,text:message.transcript.trim()});
        if(message.type==='Termination')stop();
      });if(active!==s)return;
      const code=`class RepDictate extends AudioWorkletProcessor{constructor(){super();this.values=new Float32Array(8192);this.n=0;}process(inputs){for(const x of inputs[0]?.[0]||[]){this.values[this.n++]=x;if(this.n===8192){this.port.postMessage(this.values);this.values=new Float32Array(8192);this.n=0;}}return true;}}registerProcessor('rep-dictate',RepDictate);`;
      const url=URL.createObjectURL(new Blob([code],{type:'text/javascript'}));try{await audio.audioWorklet.addModule(url);}finally{URL.revokeObjectURL(url);}if(active!==s)return;
      s.input=audio.createMediaStreamSource(stream);s.worklet=new AudioWorkletNode(audio,'rep-dictate');s.mute=audio.createGain();s.mute.gain.value=0;
      s.worklet.port.onmessage=event=>{if(active===s&&s.stt.readyState===1)s.stt.send(pcm(event.data,audio.sampleRate));};s.input.connect(s.worklet);s.worklet.connect(s.mute);s.mute.connect(audio.destination);
      s.limit=setTimeout(()=>stop(),60000);emit(s,{type:'status',text:'Listening'});
    }catch(error){if(active===s)stop();throw error;}
  }
  globalThis.repAssemblyVoice={start,stop,dictate};
  if(typeof module!=='undefined')module.exports={pcm,splitText};
})();
