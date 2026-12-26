package dev.reptogether;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.http.MediaType;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;
import static org.assertj.core.api.Assertions.*;
import com.jayway.jsonpath.JsonPath;
import java.time.*;
import java.util.*;

@SpringBootTest(properties={"spring.datasource.url=jdbc:h2:mem:fitness;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1","app.limits.guests-per-hour=100","app.limits.writes-per-minute=1000"})
@AutoConfigureMockMvc
class FitnessTest {
  @Autowired MockMvc mvc;
  String token(String name) throws Exception {
    String result=mvc.perform(post("/api/guests").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\""+name+"\",\"goal\":3,\"minutes\":10,\"kind\":\"Walk\",\"zone\":\"UTC\"}"))
      .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    return "Bearer "+JsonPath.<String>read(result,"$.token");
  }
  String activity(String id,String date,String text){return "{\"clientId\":\""+id+"\",\"kind\":\"Walk\",\"minutes\":10,\"localDate\":\""+date+"\",\"reflection\":\""+text+"\",\"source\":\"manual\"}";}
  String save(String auth,String client,String text) throws Exception {
    String r=mvc.perform(post("/api/activities").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON)
      .content(activity(client,LocalDate.now(ZoneOffset.UTC).toString(),text))).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    return JsonPath.read(r,"$.id");
  }
  @Test void requiresIdentityAndIsolatesActivities() throws Exception {
    mvc.perform(get("/api/activities")).andExpect(status().isUnauthorized());
    String alice=token("Alice"),bob=token("Bob"),id=save(alice,"first","private");
    mvc.perform(get("/api/activities").header("Authorization",bob)).andExpect(content().json("[]"));
    mvc.perform(delete("/api/activities/"+id).header("Authorization",bob)).andExpect(status().isNotFound());
  }
  @Test void retriesDoNotDuplicateAndLongTextSurvives() throws Exception {
    String auth=token("Long text"),text="x".repeat(10000);
    String first=save(auth,"retry",text);assertThat(save(auth,"retry",text)).isEqualTo(first);
    mvc.perform(get("/api/activities").header("Authorization",auth)).andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].reflection").value(text));
    mvc.perform(post("/api/activities").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON)
      .content(activity("too_long",LocalDate.now(ZoneOffset.UTC).toString(),text+"x"))).andExpect(status().isBadRequest());
  }
  @Test void rejectsFutureDates() throws Exception {
    mvc.perform(post("/api/activities").header("Authorization",token("Future")).contentType(MediaType.APPLICATION_JSON)
      .content(activity("future",LocalDate.now(ZoneOffset.UTC).plusDays(1).toString(),""))).andExpect(status().isBadRequest());
  }
  @Test void crewsShareActivityButNeverReflections() throws Exception {
    String a=token("Crew Alice"),b=token("Crew Bob"),outsider=token("Other");
    String c=mvc.perform(post("/api/crew").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Little moves\"}"))
      .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    String code=JsonPath.read(c,"$.invite_code");
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isOk());
    String id=save(a,"crew_first","PRIVATE_REFLECTION"); save(a,"crew_second","");
    String feed=mvc.perform(get("/api/crew").header("Authorization",b)).andExpect(status().isOk()).andExpect(jsonPath("$.credit").value(1)).andReturn().getResponse().getContentAsString();
    assertThat(feed).doesNotContain("PRIVATE_REFLECTION");
    mvc.perform(post("/api/crew/cheers/"+id).header("Authorization",outsider)).andExpect(status().isForbidden());
    mvc.perform(post("/api/crew/cheers/"+id).header("Authorization",b)).andExpect(status().isNoContent());
    mvc.perform(post("/api/crew/cheers/"+id).header("Authorization",b)).andExpect(status().isNoContent());
    String refreshed=mvc.perform(get("/api/crew").header("Authorization",b)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    List<Number> cheers=JsonPath.read(refreshed,"$.feed[?(@.id=='"+id+"')].cheers");
    assertThat(cheers).hasSize(1); assertThat(cheers.getFirst().intValue()).isEqualTo(1);
  }
  @Test void progressHandlesGapsDuplicatesAndWeekBoundaries() {
    LocalDate today=LocalDate.of(2026,12,24);
    var dates=List.of(today.minusDays(1),today.minusDays(2),today.minusDays(2),today.minusDays(9));
    assertThat(Progress.currentStreak(dates,today)).isEqualTo(2);
    assertThat(Progress.bestStreak(dates)).isEqualTo(2);
    assertThat(Progress.weeklyCredit(dates,today,1)).isEqualTo(1);
    assertThat(Progress.currentStreak(List.of(today.minusDays(5),today),today)).isEqualTo(1);
  }
  @Test void eraseRevokesGuestAndRemovesHistory() throws Exception {
    String auth=token("Delete me"); save(auth,"delete","");
    mvc.perform(delete("/api/me").header("Authorization",auth)).andExpect(status().isNoContent());
    mvc.perform(get("/api/me").header("Authorization",auth)).andExpect(status().isUnauthorized());
  }
  @Test void changingPreferencesPreservesHistoryAndUpdatesCrewTarget() throws Exception {
    String a=token("Preferences");save(a,"before_change","keep this");
    mvc.perform(post("/api/crew").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Adaptable crew\"}")).andExpect(status().isOk());
    mvc.perform(put("/api/me").header("Authorization",a).contentType(MediaType.APPLICATION_JSON)
      .content("{\"name\":\"New name\",\"goal\":1,\"minutes\":5,\"kind\":\"Mobility\",\"zone\":\"UTC\"}"))
      .andExpect(status().isOk()).andExpect(jsonPath("$.name").value("New name"));
    mvc.perform(get("/api/activities").header("Authorization",a)).andExpect(jsonPath("$.length()").value(1)).andExpect(jsonPath("$[0].reflection").value("keep this"));
    mvc.perform(get("/api/crew").header("Authorization",a)).andExpect(jsonPath("$.target").value(1)).andExpect(jsonPath("$.credit").value(1));
  }
  @Test void smallCrewsAreCappedAndEmptyInvitesAreRetired() throws Exception {
    String owner=token("Crew owner");
    String c=mvc.perform(post("/api/crew").header("Authorization",owner).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Small crew\"}"))
      .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    String code=JsonPath.read(c,"$.invite_code");
    for(int i=0;i<7;i++) {
      String fresh=mvc.perform(get("/api/crew").header("Authorization",owner)).andReturn().getResponse().getContentAsString();
      code=JsonPath.read(fresh,"$.invite_code");
      mvc.perform(post("/api/crew/join").header("Authorization",token("Member"+i)).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isOk());
    }
    code=JsonPath.read(mvc.perform(get("/api/crew").header("Authorization",owner)).andReturn().getResponse().getContentAsString(),"$.invite_code");
    mvc.perform(post("/api/crew/join").header("Authorization",token("Ninth person")).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isConflict());
    mvc.perform(post("/api/crew/join").header("Authorization",owner).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isOk());
    String lone=token("Lone creator");
    String empty=mvc.perform(post("/api/crew").header("Authorization",lone).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Temporary\"}"))
      .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    mvc.perform(delete("/api/crew").header("Authorization",lone)).andExpect(status().isNoContent());
    mvc.perform(post("/api/crew/join").header("Authorization",lone).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+JsonPath.<String>read(empty,"$.invite_code")+"\"}")).andExpect(status().isNotFound());
  }

  @Test void customMovementsWorkAcrossProfileAndActivity() throws Exception {
    String auth=token("Custom");
    mvc.perform(put("/api/me").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON)
      .content("{\"name\":\"Custom\",\"goal\":1,\"minutes\":15,\"kind\":\"Cycling\",\"zone\":\"UTC\"}"))
      .andExpect(status().isOk()).andExpect(jsonPath("$.kind").value("Cycling"));
    mvc.perform(post("/api/activities").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON)
      .content(activity("cycling",LocalDate.now(ZoneOffset.UTC).toString(),"").replace("Walk","Cycling")))
      .andExpect(status().isOk()).andExpect(jsonPath("$.kind").value("Cycling"));
  }
  @Test void invitesAreSingleUseButMembershipAndChatPersist() throws Exception {
    String a=token("Chat owner"),b=token("Chat friend"),other=token("Chat outsider");
    String created=mvc.perform(post("/api/crew").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Chat crew\"}")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    String code=JsonPath.read(created,"$.invite_code");
    String invite="{\"code\":\""+code+"\"}";
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content(invite)).andExpect(status().isOk());
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content(invite)).andExpect(status().isOk());
    mvc.perform(post("/api/crew/join").header("Authorization",other).contentType(MediaType.APPLICATION_JSON).content(invite)).andExpect(status().isGone());
    String message="{\"id\":\"chat-retry\",\"text\":\"Shall we walk today?\"}";
    for(int i=0;i<2;i++)mvc.perform(post("/api/crew/messages").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content(message)).andExpect(status().isOk()).andExpect(jsonPath("$.length()").value(1));
    mvc.perform(get("/api/crew/messages").header("Authorization",b)).andExpect(jsonPath("$[0].body").value("Shall we walk today?")).andExpect(jsonPath("$[0].mine").value(false));
    mvc.perform(get("/api/crew/messages").header("Authorization",other)).andExpect(status().isForbidden());
    mvc.perform(delete("/api/crew/messages/chat-retry").header("Authorization",b)).andExpect(status().isNotFound());
    mvc.perform(delete("/api/crew").header("Authorization",b)).andExpect(status().isNoContent());
    mvc.perform(get("/api/crew/messages").header("Authorization",b)).andExpect(status().isForbidden());
    mvc.perform(delete("/api/crew/messages/chat-retry").header("Authorization",a)).andExpect(status().isOk());
    mvc.perform(get("/api/crew/messages").header("Authorization",a)).andExpect(jsonPath("$.length()").value(0));
  }
  @Test void timedSessionsAreTodayOnlyWhileManualHistoryIsExplicit() throws Exception {
    String auth=token("Today only");String yesterday=LocalDate.now(ZoneOffset.UTC).minusDays(1).toString();
    mvc.perform(post("/api/activities").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content(activity("old-timer",yesterday,"").replace("manual","timer"))).andExpect(status().isBadRequest());
    mvc.perform(post("/api/activities").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content(activity("old-manual",yesterday,""))).andExpect(status().isOk());
  }
  @Test void onlyOwnerCanDeleteCrewAndPersonalHistorySurvives() throws Exception {
    String a=token("Owner"),b=token("Member");
    String crew=mvc.perform(post("/api/crew").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Delete test\"}"))
      .andExpect(jsonPath("$.canDelete").value(true)).andReturn().getResponse().getContentAsString();
    String code=JsonPath.read(crew,"$.invite_code");
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}"))
      .andExpect(jsonPath("$.canDelete").value(false));
    save(a,"keep-after-crew-delete","private");
    mvc.perform(post("/api/crew/messages").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"crew-delete-message\",\"text\":\"Hello\"}")).andExpect(status().isOk());
    mvc.perform(delete("/api/crew/all").header("Authorization",b)).andExpect(status().isForbidden());
    mvc.perform(delete("/api/crew/all").header("Authorization",a)).andExpect(status().isNoContent());
    mvc.perform(get("/api/crew").header("Authorization",b)).andExpect(content().json("{}"));
    mvc.perform(get("/api/crew/messages").header("Authorization",b)).andExpect(status().isForbidden());
    mvc.perform(get("/api/activities").header("Authorization",a)).andExpect(jsonPath("$.length()").value(1));
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isNotFound());
  }
  @Test void crewOwnershipTransfersWhenOwnerLeavesOrDeletesProfile() throws Exception {
    String a=token("Transfer owner"),b=token("Transfer member");
    String crew=mvc.perform(post("/api/crew").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Transfer\"}"))
      .andReturn().getResponse().getContentAsString();
    String code=JsonPath.read(crew,"$.invite_code");
    mvc.perform(post("/api/crew/join").header("Authorization",b).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+code+"\"}")).andExpect(status().isOk());
    mvc.perform(delete("/api/crew").header("Authorization",a)).andExpect(status().isNoContent());
    mvc.perform(get("/api/crew").header("Authorization",b)).andExpect(jsonPath("$.canDelete").value(true));
    String next=JsonPath.read(mvc.perform(get("/api/crew").header("Authorization",b)).andReturn().getResponse().getContentAsString(),"$.invite_code");
    mvc.perform(post("/api/crew/join").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"code\":\""+next+"\"}")).andExpect(status().isOk());
    mvc.perform(delete("/api/me").header("Authorization",b)).andExpect(status().isNoContent());
    mvc.perform(get("/api/crew").header("Authorization",a)).andExpect(jsonPath("$.canDelete").value(true));
  }
  @Test void photoIsValidatedScopedAndRemovable() throws Exception {
    String a=token("Photo owner"),b=token("Photo outsider");
    var image=new java.awt.image.BufferedImage(64,64,java.awt.image.BufferedImage.TYPE_INT_RGB);
    var output=new java.io.ByteArrayOutputStream();javax.imageio.ImageIO.write(image,"JPEG",output);
    String photo="data:image/jpeg;base64,"+Base64.getEncoder().encodeToString(output.toByteArray());
    mvc.perform(put("/api/me/photo").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"photo\":\""+photo+"\"}"))
      .andExpect(status().isOk()).andExpect(jsonPath("$.photo").value(org.hamcrest.Matchers.startsWith("data:image/jpeg;base64,")));
    mvc.perform(get("/api/me").header("Authorization",b)).andExpect(jsonPath("$.photo").value(""));
    mvc.perform(put("/api/me/photo").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"photo\":\"data:image/jpeg;base64,bm90YW5pbWFnZQ==\"}")).andExpect(status().isBadRequest());
    mvc.perform(put("/api/me/photo").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"photo\":\"data:image/svg+xml,evil\"}")).andExpect(status().isBadRequest());
    mvc.perform(put("/api/me/photo").header("Authorization",a).contentType(MediaType.APPLICATION_JSON).content("{\"photo\":\"\"}"))
      .andExpect(status().isOk()).andExpect(jsonPath("$.photo").value(""));
  }

  @Test void multipleCirclesKeepMembershipOwnershipAndChatIsolated() throws Exception {
    String auth=token("Two circles"),outsider=token("Circle outsider");
    String one=mvc.perform(post("/api/crew").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"First circle\"}")).andReturn().getResponse().getContentAsString();
    String id=JsonPath.read(one,"$.id");
    mvc.perform(post("/api/crew/messages?circle="+id).header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"circle-isolation\",\"text\":\"First circle only\"}")).andExpect(status().isOk());
    mvc.perform(post("/api/crew").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Second circle\"}")).andExpect(status().isOk());
    mvc.perform(get("/api/circles").header("Authorization",auth)).andExpect(jsonPath("$.length()").value(2));
    mvc.perform(get("/api/crew?circle="+id).header("Authorization",auth)).andExpect(jsonPath("$.canDelete").value(true));
    mvc.perform(get("/api/crew/messages").header("Authorization",auth)).andExpect(content().json("[]"));
    mvc.perform(get("/api/crew/messages?circle="+id).header("Authorization",auth)).andExpect(jsonPath("$[0].body").value("First circle only"));
    mvc.perform(get("/api/crew/messages?circle="+id).header("Authorization",outsider)).andExpect(status().isForbidden());
    mvc.perform(put("/api/crew/active").header("Authorization",outsider).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\""+id+"\"}")).andExpect(status().isForbidden());
    mvc.perform(delete("/api/crew?circle="+id).header("Authorization",auth)).andExpect(status().isNoContent());
    mvc.perform(get("/api/circles").header("Authorization",auth)).andExpect(jsonPath("$.length()").value(1));
  }
  @Test void activityChatUpdatesRespectSharingAndDeletion() throws Exception {
    String auth=token("Shared updates");
    String crew=mvc.perform(post("/api/crew").header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Updates\"}")).andReturn().getResponse().getContentAsString();
    String id=JsonPath.read(crew,"$.id"),activity=save(auth,"update-chat","SECRET_REFLECTION");
    String history=mvc.perform(get("/api/crew/messages?circle="+id).header("Authorization",auth)).andExpect(jsonPath("$[0].activity").value(true)).andReturn().getResponse().getContentAsString();
    assertThat(history).contains("1 of 3 movement days").doesNotContain("SECRET_REFLECTION");
    mvc.perform(put("/api/crew/messages/sharing?circle="+id).header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"enabled\":false}")).andExpect(status().isOk());
    mvc.perform(get("/api/crew/messages?circle="+id).header("Authorization",auth)).andExpect(content().json("[]"));
    mvc.perform(get("/api/crew").header("Authorization",auth)).andExpect(jsonPath("$.credit").value(0)).andExpect(jsonPath("$.target").value(0));
    mvc.perform(put("/api/crew/messages/sharing?circle="+id).header("Authorization",auth).contentType(MediaType.APPLICATION_JSON).content("{\"enabled\":true}")).andExpect(status().isOk());
    mvc.perform(delete("/api/activities/"+activity).header("Authorization",auth)).andExpect(status().isNoContent());
    mvc.perform(get("/api/crew/messages?circle="+id).header("Authorization",auth)).andExpect(content().json("[]"));
  }

}
