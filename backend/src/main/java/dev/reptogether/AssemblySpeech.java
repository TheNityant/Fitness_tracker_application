package dev.reptogether;
import java.util.*;
import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.client.RestClient;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
@Service
public class AssemblySpeech {
  private final String key,endpoint,moveVoice,restVoice;
  private final RestClient client;
  public AssemblySpeech(@Value("${ASSEMBLYAI_API_KEY:}")String key,
      @Value("${ASSEMBLYAI_TOKEN_URL:https://token.assemblyai.com/v1/token}")String endpoint,
      @Value("${ASSEMBLYAI_MOVE_VOICE:aai-montgomery}")String moveVoice,
      @Value("${ASSEMBLYAI_REST_VOICE:aai-kyla}")String restVoice) {
    this.key=key;this.endpoint=endpoint;this.moveVoice=moveVoice;this.restVoice=restVoice;
    var factory=new SimpleClientHttpRequestFactory();factory.setConnectTimeout(3000);factory.setReadTimeout(10000);
    client=RestClient.builder().requestFactory(factory).build();
  }
  public boolean available(){return !key.isBlank();}
  private String token(String product){
    var body=Map.of("product",product,"expires_in_seconds",60,"max_session_duration_seconds",300);
    var response=client.post().uri(endpoint).header("Authorization",key).body(body).retrieve().body(Map.class);
    if(response==null || !(response.get("token") instanceof String value) || value.isBlank())throw new IllegalStateException();
    return value;
  }
  public Map<String,Object> dictation(){
    if(!available())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Configure AssemblyAI to dictate messages.");
    try{return Map.of("transport","dictation","sttToken",token("streaming"),"maxSeconds",60);}
    catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"Could not start dictation. Check AssemblyAI account access.");}
  }
  public Map<String,Object> session(String persona){
    if(!available())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Speech is not available.");
    String voice=persona.equals("move")?moveVoice:restVoice;
    if(!voice.matches("[A-Za-z0-9_-]{1,100}"))throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Speech voice is not configured correctly.");
    try{return Map.of("transport","assemblyai","sttToken",token("streaming"),"ttsToken",token("tts"),"voiceId",voice,"maxSeconds",300);}
    catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"Could not start AssemblyAI speech. Check account access and retry.");}
  }
}
