package dev.reptogether;
import org.junit.jupiter.api.Test;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.atomic.AtomicReference;
import static org.assertj.core.api.Assertions.*;
class CompanionProviderTest {
  @Test void oneGeminiKeySupportsNativeTextWithHistoryAndVoiceAvailability() throws Exception {
    var request=new AtomicReference<String>();var key=new AtomicReference<String>();
    var server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
    server.createContext("/models/test:generateContent",e->{request.set(new String(e.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));key.set(e.getRequestHeaders().getFirst("x-goog-api-key"));byte[] body="{\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"Take a comfortable break.\"}]}}]}".getBytes(StandardCharsets.UTF_8);e.getResponseHeaders().add("Content-Type","application/json");e.sendResponseHeaders(200,body.length);e.getResponseBody().write(body);e.close();});
    server.start();
    try {
      var provider=new CompanionProvider("","","","test-only","test","http://127.0.0.1:"+server.getAddress().getPort(),"test-live");
      assertThat(provider.available()).isTrue();assertThat(provider.voiceAvailable()).isTrue();assertThat(provider.textProvider()).isEqualTo("Gemini");
      String reply=provider.reply("You are an AI companion",List.of(Map.of("role","user","content","I walked"),Map.of("role","assistant","content","How did it feel?"),Map.of("role","user","content","Tired")));
      assertThat(reply).isEqualTo("Take a comfortable break.");assertThat(key.get()).isEqualTo("test-only");assertThat(request.get()).contains("systemInstruction","model","I walked","Tired");
    }finally{server.stop(0);}
  }
  @Test void compatibleTextProviderSendsPriorConversationAndUsesBearerAuth() throws Exception {
    var request=new AtomicReference<String>();var auth=new AtomicReference<String>();
    var server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
    server.createContext("/chat/completions",e->{request.set(new String(e.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));auth.set(e.getRequestHeaders().getFirst("Authorization"));byte[] body="{\"choices\":[{\"message\":{\"content\":\"Try a gentle start.\"}}]}".getBytes(StandardCharsets.UTF_8);e.getResponseHeaders().add("Content-Type","application/json");e.sendResponseHeaders(200,body.length);e.getResponseBody().write(body);e.close();});
    server.start();
    try {
      var provider=new CompanionProvider("fixture-key","nvidia/test","http://127.0.0.1:"+server.getAddress().getPort()+"/chat/completions","","","","");
      assertThat(provider.reply("You are AI",List.of(Map.of("role","user","content","Earlier turn"),Map.of("role","assistant","content","Earlier answer"),Map.of("role","user","content","New turn")))).isEqualTo("Try a gentle start.");
      assertThat(auth.get()).isEqualTo("Bearer fixture-key");assertThat(request.get()).contains("Earlier turn","Earlier answer","New turn","nvidia/test","\"stream\":false");
      var named=new CompanionProvider("fixture-key","nvidia/test","https://integrate.api.nvidia.com/v1/chat/completions","","","","");
      assertThat(named.textProvider()).isEqualTo("NVIDIA Nemotron");assertThat(named.voiceAvailable()).isFalse();
    }finally{server.stop(0);}
  }

}
