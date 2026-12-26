package dev.reptogether;
import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
import java.util.*;
import java.time.Instant;
@Service
public class CompanionProvider {
  private final String key,model,url,nebiusKey,nebiusModel,nebiusUrl,geminiKey,geminiBase,liveModel;
  private final RestClient client;
  public CompanionProvider(@Value("${COMPANION_API_KEY:}") String key,@Value("${COMPANION_MODEL:}") String model,
      @Value("${COMPANION_URL:https://openrouter.ai/api/v1/chat/completions}") String url,
      @Value("${NEBIUS_API_KEY:}") String nebiusKey,
      @Value("${NEBIUS_MODEL:nvidia/Nemotron-3_5-Lightning}") String nebiusModel,
      @Value("${NEBIUS_URL:https://api.tokenfactory.nebius.com/v1/chat/completions}") String nebiusUrl,
      @Value("${GEMINI_API_KEY:}") String geminiKey,
      @Value("${GEMINI_BASE_URL:https://generativelanguage.googleapis.com/v1beta}") String geminiBase,
      @Value("${GEMINI_LIVE_MODEL:gemini-live-1}") String liveModel) {
    this.key=key;this.model=model;this.url=url;this.nebiusKey=nebiusKey;this.nebiusModel=nebiusModel;this.nebiusUrl=nebiusUrl;
    this.geminiKey=geminiKey;this.geminiBase=geminiBase.replaceAll("/+$","");this.liveModel=liveModel;
    var factory=new SimpleClientHttpRequestFactory();factory.setConnectTimeout(3000);factory.setReadTimeout(10000);
    client=RestClient.builder().requestFactory(factory).build();
  }
  private boolean primaryReady(){return !key.isBlank()&&!model.isBlank();}
  private boolean nebiusReady(){return !nebiusKey.isBlank()&&!nebiusModel.isBlank();}
  public boolean available(){return primaryReady()||nebiusReady();}
  public boolean voiceAvailable(){return !geminiKey.isBlank()&&!liveModel.isBlank();}
  public String textProvider(){
    if(!primaryReady())return nebiusReady()?"Nebius Nemotron":"Unavailable";
    String name=url.startsWith("https://integrate.api.nvidia.com/")?"NVIDIA Nemotron":url.startsWith("https://openrouter.ai/")?"OpenRouter":url.startsWith("https://api.tokenfactory.nebius.com/")?"Nebius Nemotron":"Configured text provider";
    return name+(nebiusReady()?" (Nebius fallback)":"");
  }
  public String reply(String system,List<Map<String,String>> messages) {
    if(!available())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"The text companion needs server-side Nebius or primary provider configuration.");
    try {
      if(primaryReady()) {
        try {return completion(key,model,url,system,messages);}
        catch(RestClientResponseException e) {
          if(!nebiusReady() || !(e.getStatusCode().value()==429 || e.getStatusCode().is5xxServerError()))throw e;
        }catch(ResourceAccessException e){if(!nebiusReady())throw e;}
      }
      return completion(nebiusKey,nebiusModel,nebiusUrl,system,messages);
    }catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"The companion could not reply. Your saved conversation is unchanged. Try again.");}
  }
  private String completion(String apiKey,String selectedModel,String endpoint,String system,List<Map<String,String>> messages) {
    var prompt=new ArrayList<Map<String,String>>();prompt.add(Map.of("role","system","content",system));prompt.addAll(messages);
    var payload=new HashMap<String,Object>();payload.put("model",selectedModel);payload.put("messages",prompt);payload.put("max_tokens",1200);payload.put("stream",false);
    if(selectedModel.equals("nvidia/Nemotron-3_5-Lightning") || (endpoint.startsWith("https://integrate.api.nvidia.com/") && selectedModel.contains("nemotron-3.5-lightning")))payload.put("chat_template_kwargs",Map.of("enable_thinking",false));
    var response=client.post().uri(endpoint).header("Authorization","Bearer "+apiKey).body(payload).retrieve().body(Map.class);
    var choice=(Map<?,?>)((List<?>)response.get("choices")).getFirst();Object content=((Map<?,?>)choice.get("message")).get("content");
    if(!(content instanceof String answer)||answer.isBlank()||answer.length()>10000)throw new IllegalStateException("Unusable companion reply");
    return answer;
  }
  public String imageReply(String system,List<Map<String,String>> messages,String image) {
    if(!nebiusReady())throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Image understanding needs the Nebius API key.");
    String visionModel=System.getenv().getOrDefault("NEBIUS_VISION_MODEL","nvidia/Nemotron-3.5-Super-VL");
    try {
      var prompt=new ArrayList<Map<String,Object>>();
      prompt.add(Map.of("role","system","content",system+" You can inspect the attached image. Only state legible values; do not guess label numbers, serving size or medical safety. Ask for a clearer image when unsure."));
      for(int i=0;i<messages.size();i++){
        var m=messages.get(i);
        if(i==messages.size()-1)prompt.add(Map.of("role","user","content",List.of(Map.of("type","text","text",m.get("content")),Map.of("type","image_url","image_url",Map.of("url",image)))));
        else prompt.add(Map.of("role",m.get("role"),"content",m.get("content")));
      }
      var response=client.post().uri(nebiusUrl).header("Authorization","Bearer "+nebiusKey).body(Map.of("model",visionModel,"messages",prompt,"max_tokens",1200,"stream",false)).retrieve().body(Map.class);
      var choice=(Map<?,?>)((List<?>)response.get("choices")).getFirst();Object content=((Map<?,?>)choice.get("message")).get("content");
      if(!(content instanceof String answer)||answer.isBlank()||answer.length()>10000)throw new IllegalStateException();
      return answer;
    }catch(Exception e){throw new ResponseStatusException(BAD_GATEWAY,"Image understanding is unavailable. Check vision model access or try again.");}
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
