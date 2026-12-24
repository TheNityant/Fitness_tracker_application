package dev.reptogether;
import org.springframework.web.bind.annotation.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.dao.DuplicateKeyException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import static org.springframework.http.HttpStatus.*;
import java.util.*;
import java.time.Instant;
@RestController
@RequestMapping("/api/crew/messages")
public class CrewChatController {
  private final FitnessStore store; private final JdbcTemplate db;
  public CrewChatController(FitnessStore store,JdbcTemplate db){this.store=store;this.db=db;}
  public record Message(@NotBlank @Pattern(regexp="[A-Za-z0-9_-]{1,80}") String id,@NotBlank @Size(max=2000) String text){}
  @GetMapping public List<Map<String,Object>> history(@RequestHeader(value="Authorization",required=false) String auth) {
    String crew=store.requireCrew(auth);
    var rows=db.queryForList("SELECT m.id,m.body,m.created_at,p.name,m.author_id FROM crew_messages m JOIN profiles p ON p.id=m.author_id WHERE m.crew_id=? ORDER BY m.created_at DESC,m.id DESC LIMIT 50",crew);
    String owner=store.user(auth).get("id").toString();
    for(var row:rows) row.put("mine",owner.equals(row.get("author_id")));
    Collections.reverse(rows);return rows;
  }
  @PostMapping @Transactional public List<Map<String,Object>> send(@RequestHeader(value="Authorization",required=false) String auth,@Valid @RequestBody Message message) {
    String crew=store.requireCrew(auth),owner=store.user(auth).get("id").toString();
    db.queryForObject("SELECT id FROM crews WHERE id=? FOR UPDATE",String.class,crew);
    // Recheck membership after the crew lock, so a concurrent leave cannot authorize a send.
    if(!crew.equals(store.requireCrew(auth))) throw new ResponseStatusException(CONFLICT,"Your crew changed. Refresh and retry.");
    var existing=db.queryForList("SELECT author_id,crew_id,body FROM crew_messages WHERE id=?",message.id());
    if(!existing.isEmpty()) {
      var row=existing.getFirst();
      if(!owner.equals(row.get("author_id"))||!crew.equals(row.get("crew_id"))||!message.text().equals(row.get("body"))) throw new ResponseStatusException(CONFLICT,"This message ID has already been used.");
    } else {
      try {db.update("INSERT INTO crew_messages(id,crew_id,author_id,body,created_at) VALUES(?,?,?,?,?)",message.id(),crew,owner,message.text(),Instant.now().toString());}
      catch(DuplicateKeyException e){throw new ResponseStatusException(CONFLICT,"Message changed. Refresh and retry.");}
    }
    return history(auth);
  }
  @DeleteMapping("/{id}") public void delete(@RequestHeader(value="Authorization",required=false) String auth,@PathVariable String id) {
    String crew=store.requireCrew(auth),owner=store.user(auth).get("id").toString();
    if(db.update("DELETE FROM crew_messages WHERE id=? AND author_id=? AND crew_id=?",id,owner,crew)==0) throw new ResponseStatusException(NOT_FOUND,"Message not found.");
  }
}
