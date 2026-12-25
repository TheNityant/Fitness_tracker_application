package dev.reptogether;
import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.client.RestClient;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
import java.util.*;
import java.time.Instant;
@Service
public class CompanionProvider {
  private final String key,model,url,geminiKey,geminiModel,geminiBase,liveModel;
  private final RestClient client;
  public CompanionProvider(@Value("${COMPANION_API_KEY:}") String key,@Value("${COMPANION_MODEL:}") String model,
      @Value("${COMPANION_URL:https://openrouter.ai/api/v1/chat/completions}") String url,
      @Value("${GEMINI_API_KEY:}") String geminiKey,@Value("${GEMINI_TEXT_MODEL:}") String geminiModel,
      @Value("${GEMINI_BASE_URL:https://generativelanguage.googleapis.com/v1beta}") String geminiBase,
      @Value("${GEMINI_LIVE_MODEL:gemini-live-1}") String liveModel) {
    this.key=key;this.model=model;this.url=url;this.geminiKey=geminiKey;this.geminiModel=geminiModel;this.geminiBase=geminiBase.replaceAll("/+$","");this.liveModel=liveModel;
    var factory=new SimpleClientHttpRequestFactory();factory.setConnectTimeout(3000);factory.setReadTimeout(10000);
    client=RestClient.builder().requestFactory(factory).build();
  }
  public boolean available(){return (!key.isBlank()&&!model.isBlank())||(!geminiKey.isBlank()&&!geminiModel.isBlank());}
  public boolean voiceAvailable(){return !geminiKey.isBlank()&&!liveModel.isBlank();}
  public String textProvider(){return !key.isBlank()&&!model.isBlank()?(url.contains("integrate.api.nvidia.com/")?"NVIDIA Nemotron":url.contains("openrouter.ai/")?"OpenRouter":"Configured text provider"):"Gemini";}
  public String reply(String system,List<Map<String,String>> messages) {
    if(!available())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"The text companion is not configured yet.");
    try {
      String answer;
      if(!key.isBlank()&&!model.isBlank()) {
        var prompt=new ArrayList<Map<String,String>>();prompt.add(Map.of("role","system","content",system));prompt.addAll(messages);
        var payload=new HashMap<String,Object>();payload.put("model",model);payload.put("messages",prompt);payload.put("max_tokens",500);payload.put("stream",false);
        if(url.startsWith("https://integrate.api.nvidia.com/") && model.contains("nemotron-3.5-lightning"))payload.put("chat_template_kwargs",Map.of("enable_thinking",false));
        var response=client.post().uri(url).header("Authorization","Bearer "+key).body(payload).retrieve().body(Map.class);
        var choice=(Map<?,?>)((List<?>)response.get("choices")).getFirst();answer=((Map<?,?>)choice.get("message")).get("content").toString();
      }else {
        if(!geminiModel.matches("[A-Za-z0-9._-]{1,100}"))throw new IllegalStateException();
        var contents=messages.stream().map(m->Map.of("role",m.get("role").equals("assistant")?"model":"user","parts",List.of(Map.of("text",m.get("content"))))).toList();
        var response=client.post().uri(geminiBase+"/models/"+geminiModel+":generateContent").header("x-goog-api-key",geminiKey)
          .body(Map.of("systemInstruction",Map.of("parts",List.of(Map.of("text",system))),"contents",contents,"generationConfig",Map.of("maxOutputTokens",500))).retrieve().body(Map.class);
        var candidate=(Map<?,?>)((List<?>)response.get("candidates")).getFirst();var parts=(List<?>)((Map<?,?>)candidate.get("content")).get("parts");
        var text=new StringBuilder();for(var part:parts){Object value=((Map<?,?>)part).get("text");if(value!=null)text.append(value);}
        answer=text.toString();
      }
      if(answer.isBlank()||answer.length()>10000)throw new IllegalStateException();return answer;
    }catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"The companion could not reply. Your saved conversation is unchanged. Try again.");}
  }
  public Map<String,Object> liveToken(String system) {
    if(!voiceAvailable())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Live voice needs the server's Gemini API configuration.");
    if(!liveModel.matches("[A-Za-z0-9._-]{1,100}"))throw new ResponseStatusException(SERVICE_UNAVAILABLE,"The live model is not configured correctly.");
    var setup=Map.of("model","models/"+liveModel,"generationConfig",Map.of("responseModalities",List.of("AUDIO")),"systemInstruction",Map.of("parts",List.of(Map.of("text",system))),"inputAudioTranscription",Map.of(),"outputAudioTranscription",Map.of());
    try {
      var now=Instant.now();var response=client.post().uri(geminiBase+"/auth_tokens").header("x-goog-api-key",geminiKey)
        .body(Map.of("uses",1,"expireTime",now.plusSeconds(300).toString(),"newSessionExpireTime",now.plusSeconds(60).toString(),"bidiGenerateContentSetup",setup)).retrieve().body(Map.class);
      Object name=response.get("name");if(!(name instanceof String token)||!token.startsWith("auth_tokens/"))throw new IllegalStateException();
      return Map.of("token",name,"setup",setup,"maxSeconds",300);
    }catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"Could not start Gemini voice. Check server model access and retry.");}
  }
}
