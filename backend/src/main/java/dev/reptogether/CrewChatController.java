package dev.reptogether;
import org.springframework.web.bind.annotation.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import static org.springframework.http.HttpStatus.*;
import java.util.*;
import java.time.Instant;
import java.util.regex.Pattern;
@RestController
@RequestMapping("/api/crew/messages")
public class CrewChatController {
  private final FitnessStore store; private final JdbcTemplate db;private final CompanionProvider provider;private final AssemblySpeech speech;
  public CrewChatController(FitnessStore store,JdbcTemplate db,CompanionProvider provider,AssemblySpeech speech){this.store=store;this.db=db;this.provider=provider;this.speech=speech;}
  public record Message(@NotBlank @jakarta.validation.constraints.Pattern(regexp="[A-Za-z0-9_-]{1,80}") String id,@NotBlank @Size(max=12000) String text,@Size(max=90000) String image,Boolean aiAllowed,Boolean forwarded){}
  public record Sharing(boolean enabled){}
  @PostMapping("/dictation") @Transactional public Map<String,Object> dictate(@RequestHeader(value="Authorization",required=false)String auth,@RequestParam String circle){
    String crew=store.requireCrew(auth,circle),person=store.user(auth).get("id").toString();
    long issued=db.queryForObject("SELECT voice_issued_at FROM circle_memberships WHERE profile_id=? AND crew_id=? FOR UPDATE",Long.class,person,crew),now=System.currentTimeMillis();
    if(now-issued<10000)throw new ResponseStatusException(TOO_MANY_REQUESTS,"Wait a few seconds before dictating again.");
    var result=speech.dictation();db.update("UPDATE circle_memberships SET voice_issued_at=? WHERE profile_id=? AND crew_id=?",now,person,crew);return result;
  }
  @PutMapping("/sharing") public void sharing(@RequestHeader(value="Authorization",required=false) String auth,@RequestParam String circle,@RequestBody Sharing sharing){store.shareUpdates(auth,circle,sharing.enabled());}
  @GetMapping public List<Map<String,Object>> history(@RequestHeader(value="Authorization",required=false) String auth,@RequestParam(required=false) String circle) {
    String crew=store.requireCrew(auth,circle);
    var rows=db.queryForList("SELECT m.id,m.body,m.image,m.ai_persona,m.ai_reply,m.created_at,p.name,m.author_id FROM crew_messages m JOIN profiles p ON p.id=m.author_id WHERE m.crew_id=? ORDER BY m.created_at DESC,m.id DESC LIMIT 40",crew);
    String owner=store.user(auth).get("id").toString();
    for(var row:rows) {row.put("mine",owner.equals(row.get("author_id")));row.put("activity",false);}
    var summary=store.crew(auth,crew);var people=(List<Map<String,Object>>)summary.get("members");
    var updates=db.queryForList("SELECT a.id,a.profile_id,a.kind,a.minutes,a.created_at,p.name FROM activities a JOIN profiles p ON p.id=a.profile_id JOIN circle_memberships m ON m.profile_id=p.id WHERE m.crew_id=? AND m.share_updates=TRUE AND a.local_date>=? ORDER BY a.created_at DESC LIMIT 10",crew,summary.get("week_start"));
    for(var update:updates){var member=people.stream().filter(p->p.get("id").equals(update.get("profile_id"))).findFirst().orElseThrow();
      rows.add(new HashMap<>(Map.of("id","activity_"+update.get("id"),"body",update.get("kind")+" · "+update.get("minutes")+" min\n"+member.get("credit")+" of "+member.get("goal")+" movement days this week","name",update.get("name"),"created_at",update.get("created_at"),"mine",owner.equals(update.get("profile_id")),"activity",true)));}
    rows.sort(Comparator.comparing((Map<String,Object> r)->r.get("created_at").toString()).thenComparing(r->r.get("id").toString()));return rows;
  }
  @PostMapping @Transactional public List<Map<String,Object>> send(@RequestHeader(value="Authorization",required=false) String auth,@RequestParam(required=false) String circle,@Valid @RequestBody Message message) {
    String crew=store.requireCrew(auth,circle),owner=store.user(auth).get("id").toString();
    db.queryForObject("SELECT id FROM crews WHERE id=? FOR UPDATE",String.class,crew);store.requireCrew(auth,crew);
    String image=store.cleanPhoto(message.image()==null?"":message.image());
    if(image.length()>90000)throw new ResponseStatusException(BAD_REQUEST,"Choose a smaller photo.");
    var existing=db.queryForList("SELECT author_id,crew_id,body,image FROM crew_messages WHERE id=?",message.id());
    if(!existing.isEmpty()) {
      var row=existing.getFirst();
      if(!owner.equals(row.get("author_id"))||!crew.equals(row.get("crew_id"))||!message.text().equals(row.get("body"))||!image.equals(row.get("image"))) throw new ResponseStatusException(CONFLICT,"This message ID has already been used.");
    } else {
      String persona="",reply="";var matcher=Pattern.compile("(?i)(?<![\\w])@(Milo|Sage)\\b").matcher(message.text());
      if(!Boolean.TRUE.equals(message.forwarded())&&matcher.find()){
        persona=matcher.group(1).equalsIgnoreCase("Milo")?"move":"rest";
        if(!Boolean.TRUE.equals(message.aiAllowed()))throw new ResponseStatusException(FORBIDDEN,"Confirm sharing this tagged message with the AI provider first.");
        String question=(image.isEmpty()?"":"A photo is attached but you cannot see or interpret it. Say so clearly. ")+message.text();
        var context=new ArrayList<Map<String,String>>();int size=question.length();
        for(var turn:db.queryForList("SELECT body,ai_reply FROM crew_messages WHERE crew_id=? AND author_id=? AND ai_persona=? ORDER BY created_at,id",crew,owner,persona)){String q=turn.get("body").toString(),a=turn.get("ai_reply").toString();size+=q.length()+a.length();context.add(Map.of("role","user","content",q));context.add(Map.of("role","assistant","content",a));}
        if(size>60000)throw new ResponseStatusException(BAD_REQUEST,"Your tagged conversation is full. Start a new circle or remove earlier tagged messages.");
        context.add(Map.of("role","user","content",question));
        reply=provider.reply(CompanionController.system(persona)+" This is a shared circle. Only this sender's explicitly tagged messages and your replies were supplied. Do not imply access to other members' messages or private conversations.",context);
      }
      db.update("INSERT INTO crew_messages(id,crew_id,author_id,body,image,ai_persona,ai_reply,created_at) VALUES(?,?,?,?,?,?,?,?)",message.id(),crew,owner,message.text(),image,persona,reply,Instant.now().toString());
    }
    return history(auth,crew);
  }
  @DeleteMapping("/{id}") @Transactional public void delete(@RequestHeader(value="Authorization",required=false) String auth,@RequestParam(required=false) String circle,@PathVariable String id) {
    String crew=store.requireCrew(auth,circle),owner=store.user(auth).get("id").toString();
    if(db.update("DELETE FROM crew_messages WHERE id=? AND author_id=? AND crew_id=?",id,owner,crew)==0) throw new ResponseStatusException(NOT_FOUND,"Message not found.");
  }
}
