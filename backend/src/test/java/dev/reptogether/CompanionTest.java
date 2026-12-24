package dev.reptogether;
import org.junit.jupiter.api.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.http.MediaType;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;
import static org.assertj.core.api.Assertions.*;
import com.jayway.jsonpath.JsonPath;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;
@SpringBootTest(properties={"spring.datasource.url=jdbc:h2:mem:companion;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1","COMPANION_API_KEY=test-only","COMPANION_MODEL=test-model","GEMINI_API_KEY=test-gemini"})
@AutoConfigureMockMvc
class CompanionTest {
  @Autowired MockMvc mvc;
  static HttpServer server;
  static AtomicReference<String> request=new AtomicReference<>();
  @DynamicPropertySource static void provider(DynamicPropertyRegistry registry) throws Exception {
    server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
    server.createContext("/chat",exchange->{request.set(new String(exchange.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));byte[] data="{\"choices\":[{\"message\":{\"content\":\"Try a gentle routine and take a rest.\"}}]}".getBytes(StandardCharsets.UTF_8);exchange.getResponseHeaders().add("Content-Type","application/json");exchange.sendResponseHeaders(200,data.length);exchange.getResponseBody().write(data);exchange.close();});
    server.createContext("/gemini/auth_tokens",exchange->{request.set(new String(exchange.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));byte[] data="{\"name\":\"auth_tokens/test-only\"}".getBytes(StandardCharsets.UTF_8);exchange.getResponseHeaders().add("Content-Type","application/json");exchange.sendResponseHeaders(200,data.length);exchange.getResponseBody().write(data);exchange.close();});
    server.start(); registry.add("GEMINI_BASE_URL",()->"http://127.0.0.1:"+server.getAddress().getPort()+"/gemini"); registry.add("COMPANION_URL",()->"http://127.0.0.1:"+server.getAddress().getPort()+"/chat");
  }
  @AfterAll static void stop(){if(server!=null)server.stop(0);}
  String guest() throws Exception {var response=mvc.perform(post("/api/guests").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Guest\",\"goal\":1,\"minutes\":240,\"kind\":\"Cycling\",\"zone\":\"UTC\"}")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();return "Bearer "+JsonPath.<String>read(response,"$.token");}
  @Test void consentIsolationContextRetryAndDeletion() throws Exception {
    String a=guest(),b=guest();
    mvc.perform(post("/api/companion").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"one\",\"text\":\"Help me rest\"}")).andExpect(status().isForbidden());
    mvc.perform(put("/api/companion").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"enabled\":true}")).andExpect(status().isOk());
    for(String id:new String[]{"one","one","two"}) mvc.perform(post("/api/companion").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\""+id+"\",\"text\":\"Help me rest\"}")).andExpect(status().isOk());
    assertThat(request.get()).contains("Try a gentle routine", "Help me rest");
    mvc.perform(get("/api/companion").header("Authorization",a)).andExpect(jsonPath("$.turns.length()").value(2));
    mvc.perform(get("/api/companion").header("Authorization",b)).andExpect(jsonPath("$.turns.length()").value(0)).andExpect(jsonPath("$.enabled").value(false));
    mvc.perform(delete("/api/companion").header("Authorization",a)).andExpect(jsonPath("$.turns.length()").value(0)).andExpect(jsonPath("$.enabled").value(false));
    mvc.perform(get("/api/companion")).andExpect(status().isUnauthorized());
  }
  @Test void personasHaveSeparateConsentContextAndVoiceContracts() throws Exception {
    String auth=guest();
    mvc.perform(post("/api/companion/live-session").header("Authorization",auth)).andExpect(status().isForbidden());
    mvc.perform(put("/api/companion").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"enabled\":true}")).andExpect(status().isOk());
    mvc.perform(post("/api/companion/voice-turn").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"voice-contract\",\"question\":\"Help me rest\",\"answer\":\"Try a gentle routine.\"}")).andExpect(status().isOk()).andExpect(jsonPath("$.turns[0].source").value("voice"));
    mvc.perform(get("/api/companion?persona=rest").header("Authorization",auth)).andExpect(jsonPath("$.enabled").value(false)).andExpect(jsonPath("$.turns.length()").value(0));
    mvc.perform(post("/api/companion/live-session").header("Authorization",auth)).andExpect(status().isOk()).andExpect(jsonPath("$.token").value("auth_tokens/test-only")).andExpect(jsonPath("$.history.length()").value(2));
    assertThat(request.get()).contains("bidiGenerateContentSetup","AUDIO","inputAudioTranscription","Milo");
    mvc.perform(post("/api/companion/live-session").header("Authorization",auth)).andExpect(status().isTooManyRequests());
    mvc.perform(get("/api/companion?persona=unknown").header("Authorization",auth)).andExpect(status().isBadRequest());
  }
}
