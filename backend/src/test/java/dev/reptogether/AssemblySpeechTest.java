package dev.reptogether;
import org.junit.jupiter.api.Test;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.*;
import static org.assertj.core.api.Assertions.*;
class AssemblySpeechTest {
 @Test void issuesSeparateBoundedTokensWithoutReturningApiKey() throws Exception {
  var server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);var requests=new ArrayList<String>();
  server.createContext("/token",e->{requests.add(new String(e.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));byte[] body="{\"token\":\"ephemeral\"}".getBytes(StandardCharsets.UTF_8);e.getResponseHeaders().add("Content-Type","application/json");e.sendResponseHeaders(200,body.length);e.getResponseBody().write(body);e.close();});server.start();
  try{var speech=new AssemblySpeech("private-key","http://127.0.0.1:"+server.getAddress().getPort()+"/token","aai-montgomery","aai-kyla");var session=speech.session("move");
   assertThat(session.get("transport")).isEqualTo("assemblyai");assertThat(session.toString()).doesNotContain("private-key");assertThat(requests).hasSize(2);assertThat(requests.get(0)).contains("streaming","300","60");assertThat(requests.get(1)).contains("tts");
  }finally{server.stop(0);}
 }
 @Test void unsetKeyDoesNotAdvertiseSpeech(){assertThat(new AssemblySpeech("","https://token.assemblyai.com/v1/token","aai-montgomery","aai-kyla").available()).isFalse();}
}
