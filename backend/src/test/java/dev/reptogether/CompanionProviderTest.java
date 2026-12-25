package dev.reptogether;
import org.junit.jupiter.api.Test;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import org.springframework.web.server.ResponseStatusException;
import static org.assertj.core.api.Assertions.*;
class CompanionProviderTest {
  private static final String MODEL="nvidia/Nemotron-3_5-Lightning";
  private static final List<Map<String,String>> HISTORY=List.of(Map.of("role","user","content","Earlier turn"),Map.of("role","assistant","content","Earlier answer"),Map.of("role","user","content","New turn"));
  private static class Fixture implements AutoCloseable {
    final HttpServer server;
    final AtomicInteger primaryCalls=new AtomicInteger(),nebiusCalls=new AtomicInteger();
    final AtomicReference<String> request=new AtomicReference<>(),auth=new AtomicReference<>();
    Fixture(int primaryStatus,int nebiusStatus) throws Exception {
      server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
      server.createContext("/primary",e->{primaryCalls.incrementAndGet();byte[] body=(primaryStatus==200?"{\"choices\":[{\"message\":{\"content\":\"Primary reply\"}}]}":"{}").getBytes(StandardCharsets.UTF_8);e.getRequestBody().readAllBytes();e.getResponseHeaders().add("Content-Type","application/json");e.sendResponseHeaders(primaryStatus,body.length);e.getResponseBody().write(body);e.close();});
      server.createContext("/nebius",e->{nebiusCalls.incrementAndGet();request.set(new String(e.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));auth.set(e.getRequestHeaders().getFirst("Authorization"));byte[] body=(nebiusStatus==200?"{\"choices\":[{\"message\":{\"content\":\"Nebius reply\"}}]}":"{}").getBytes(StandardCharsets.UTF_8);e.getResponseHeaders().add("Content-Type","application/json");e.sendResponseHeaders(nebiusStatus,body.length);e.getResponseBody().write(body);e.close();});
      server.start();
    }
    String url(String path){return "http://127.0.0.1:"+server.getAddress().getPort()+path;}
    CompanionProvider provider(boolean primary){return new CompanionProvider(primary?"primary-key":"",primary?"primary-model":"",url("/primary"),"nebius-key",MODEL,url("/nebius"),"","","");}
    @Override public void close(){server.stop(0);}
  }
  @Test void nebiusAloneUsesExactModelBearerAuthAndFullSavedHistory() throws Exception {
    try(var f=new Fixture(200,200)) {
      var provider=f.provider(false);assertThat(provider.available()).isTrue();assertThat(provider.textProvider()).isEqualTo("Nebius Nemotron");
      assertThat(provider.reply("You are AI",HISTORY)).isEqualTo("Nebius reply");
      assertThat(f.auth.get()).isEqualTo("Bearer nebius-key");
      assertThat(f.request.get()).contains(MODEL,"Earlier turn","Earlier answer","New turn","\"stream\":false","\"enable_thinking\":false");
      assertThat(f.primaryCalls.get()).isZero();assertThat(f.nebiusCalls.get()).isEqualTo(1);
    }
  }
  @Test void rateLimitOrServerFailureUsesOneNebiusFallbackWithTheSameContext() throws Exception {
    for(int status:new int[]{429,503})try(var f=new Fixture(status,200)) {
      var provider=f.provider(true);assertThat(provider.textProvider()).contains("Nebius fallback");
      assertThat(provider.reply("You are AI",HISTORY)).isEqualTo("Nebius reply");
      assertThat(f.primaryCalls.get()).isEqualTo(1);assertThat(f.nebiusCalls.get()).isEqualTo(1);
      assertThat(f.request.get()).contains("Earlier turn","Earlier answer","New turn");
    }
  }
  @Test void primarySuccessDoesNotCallFallback() throws Exception {
    try(var f=new Fixture(200,200)) {
      assertThat(f.provider(true).reply("You are AI",HISTORY)).isEqualTo("Primary reply");
      assertThat(f.nebiusCalls.get()).isZero();
    }
  }
  @Test void badRequestOrAuthenticationFailureDoesNotSilentlySwitchProviders() throws Exception {
    for(int status:new int[]{400,401,403})try(var f=new Fixture(status,200)) {
      assertThatThrownBy(()->f.provider(true).reply("You are AI",HISTORY)).isInstanceOf(ResponseStatusException.class);
      assertThat(f.nebiusCalls.get()).isZero();
    }
  }
  @Test void failedFallbackIsBoundedAndReturnsAnError() throws Exception {
    try(var f=new Fixture(503,503)) {
      assertThatThrownBy(()->f.provider(true).reply("You are AI",HISTORY)).isInstanceOf(ResponseStatusException.class).hasMessageContaining("saved conversation is unchanged");
      assertThat(f.primaryCalls.get()).isEqualTo(1);assertThat(f.nebiusCalls.get()).isEqualTo(1);
    }
  }
  @Test void geminiKeyEnablesOnlyExistingVoiceAndNeverTextFallback() {
    var provider=new CompanionProvider("","","","",MODEL,"https://api.tokenfactory.nebius.com/v1/chat/completions","voice-only-key","https://generativelanguage.googleapis.com/v1beta","test-live");
    assertThat(provider.available()).isFalse();assertThat(provider.voiceAvailable()).isTrue();assertThat(provider.textProvider()).isEqualTo("Unavailable");
    assertThatThrownBy(()->provider.reply("You are AI",HISTORY)).isInstanceOf(ResponseStatusException.class).hasMessageContaining("Nebius");
  }
}
