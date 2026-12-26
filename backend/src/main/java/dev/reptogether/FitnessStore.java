package dev.reptogether;

import org.springframework.stereotype.Service;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
import java.time.*;
import java.util.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@Service
public class FitnessStore {
  private final JdbcTemplate db;
  private final Clock clock;
  private boolean validKind(String value) { return value != null && !value.isBlank() && value.length() <= 20 && value.chars().noneMatch(Character::isISOControl); }
  public FitnessStore(JdbcTemplate db, Clock clock) { this.db = db; this.clock = clock; }
  public void ready() {
    try {db.queryForList("SELECT id FROM profiles LIMIT 0");}
    catch(org.springframework.dao.DataAccessException e){throw new ResponseStatusException(SERVICE_UNAVAILABLE,"Database is not ready.");}
  }
  private String uuid() { return UUID.randomUUID().toString(); }
  private static ResponseStatusException bad(String text) { return new ResponseStatusException(BAD_REQUEST, text); }
  private String hash(String token) {
    try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8))); }
    catch (java.security.NoSuchAlgorithmException e) { throw new IllegalStateException(e); }
  }
  Map<String,Object> user(String authorization) {
    if (authorization == null || !authorization.startsWith("Bearer ") || authorization.length() > 160)
      throw new ResponseStatusException(UNAUTHORIZED, "Your guest session is missing. Start a new session.");
    var rows = db.queryForList("SELECT id,name,goal,minutes,kind,zone,photo FROM profiles WHERE token_hash=?", hash(authorization.substring(7)));
    if (rows.isEmpty()) throw new ResponseStatusException(UNAUTHORIZED, "Guest session expired or unknown.");
    return rows.getFirst();
  }
  private ZoneId zone(String value) {
    try { return ZoneId.of(value); } catch (DateTimeException e) { throw bad("Choose a valid IANA time zone."); }
  }
  private void validate(FitnessController.Profile p) {
    if (!validKind(p.kind())) throw bad("Choose a movement name of 1 to 20 characters.");
    zone(p.zone());
  }
  @Transactional
  public Map<String,Object> guest(FitnessController.Profile p) {
    validate(p); String id=uuid(), token=uuid()+uuid();
    db.update("INSERT INTO profiles(id,token_hash,name,goal,minutes,kind,zone,created_at) VALUES(?,?,?,?,?,?,?,?)",
      id,hash(token),p.name().strip(),p.goal(),p.minutes(),p.kind(),p.zone(),clock.instant().toString());
    db.update("INSERT INTO memberships(profile_id,crew_id) VALUES(?,NULL)",id);
    return Map.of("token",token,"profile",Map.of("id",id,"name",p.name().strip(),"goal",p.goal(),"minutes",p.minutes(),"kind",p.kind(),"zone",p.zone()));
  }
  public Map<String,Object> profile(String auth, FitnessController.Profile p) {
    validate(p); String id=user(auth).get("id").toString();
    db.update("UPDATE profiles SET name=?,goal=?,minutes=?,kind=?,zone=? WHERE id=?",p.name().strip(),p.goal(),p.minutes(),p.kind(),p.zone(),id);
    return user(auth);
  }
  public Map<String,Object> photo(String auth,String photo) {
    String id=user(auth).get("id").toString();
    photo=cleanPhoto(photo);
    db.update("UPDATE profiles SET photo=? WHERE id=?",photo,id);return user(auth);
  }
  public String cleanPhoto(String photo) {
    if(!photo.isEmpty()) {
      if(photo.length()>120000 || !photo.startsWith("data:image/jpeg;base64,")) throw bad("Choose a small JPEG profile photo.");
      try {
        byte[] bytes=Base64.getDecoder().decode(photo.substring(23));
        try(var input=javax.imageio.ImageIO.createImageInputStream(new java.io.ByteArrayInputStream(bytes))) {
          var readers=javax.imageio.ImageIO.getImageReaders(input);
          if(!readers.hasNext()) throw new IllegalArgumentException();
          var reader=readers.next();
          try {
            reader.setInput(input);
            if(!reader.getFormatName().equalsIgnoreCase("JPEG") || reader.getWidth(0)>256 || reader.getHeight(0)>256) throw new IllegalArgumentException();
            var decoded=reader.read(0);if(decoded==null)throw new IllegalArgumentException();
            var clean=new java.io.ByteArrayOutputStream();
            if(!javax.imageio.ImageIO.write(decoded,"JPEG",clean))throw new IllegalArgumentException();
            photo="data:image/jpeg;base64,"+Base64.getEncoder().encodeToString(clean.toByteArray());
          }finally{reader.dispose();}
        }
      }catch(Exception e){throw bad("Choose a JPEG profile photo up to 256 pixels. Try uploading it again.");}
    }
    return photo;
  }
  public List<Map<String,Object>> history(String auth) {
    return db.queryForList("SELECT id,client_id,kind,minutes,local_date,reflection,source FROM activities WHERE profile_id=? ORDER BY local_date DESC,created_at DESC",user(auth).get("id"));
  }
  public Map<String,Object> log(String auth, FitnessController.Activity a) {
    var u=user(auth); String id=u.get("id").toString();
    if (!validKind(a.kind()) || !Set.of("manual","timer").contains(a.source())) throw bad("Invalid activity type or source.");
    LocalDate day;
    try { day=LocalDate.parse(a.localDate()); } catch (DateTimeException e) { throw bad("Invalid activity date."); }
    LocalDate today=LocalDate.now(clock.withZone(zone(u.get("zone").toString())));
    if(a.source().equals("timer")&&!day.equals(today)) throw bad("Timed sessions can only be saved for today.");
    if(day.isAfter(today)||day.isBefore(today.minusDays(365))) throw bad("Choose a date within the last year, through today.");
    try {
      db.update("INSERT INTO activities(id,profile_id,client_id,kind,minutes,local_date,reflection,source,created_at) VALUES(?,?,?,?,?,?,?,?,?)",
        uuid(),id,a.clientId(),a.kind(),a.minutes(),a.localDate(),a.reflection(),a.source(),clock.instant().toString());
    } catch (DuplicateKeyException ignored) { /* Retrying a committed request must not create a second completion. */ }
    return db.queryForMap("SELECT id,client_id,kind,minutes,local_date,reflection,source FROM activities WHERE profile_id=? AND client_id=?",id,a.clientId());
  }
  public void reflect(String auth,String id,String text) {
    if(db.update("UPDATE activities SET reflection=? WHERE id=? AND profile_id=?",text,id,user(auth).get("id"))==0)
      throw new ResponseStatusException(NOT_FOUND,"Activity not found.");
  }
  public void delete(String auth,String id) {
    if(db.update("DELETE FROM activities WHERE id=? AND profile_id=?",id,user(auth).get("id"))==0)
      throw new ResponseStatusException(NOT_FOUND,"Activity not found.");
  }
  private String membership(String profileId) {
    String id=db.queryForObject("SELECT crew_id FROM memberships WHERE profile_id=?",String.class,profileId);
    if(id!=null)return id;
    var remaining=db.queryForList("SELECT crew_id FROM circle_memberships WHERE profile_id=? ORDER BY crew_id LIMIT 1",String.class,profileId);
    return remaining.isEmpty()?null:remaining.getFirst();
  }
  @Transactional
  public Map<String,Object> createCrew(String auth,String name) {
    var u=user(auth);String id=uuid(),code=uuid().replace("-", "").substring(0,12).toUpperCase(Locale.ROOT);
    db.update("INSERT INTO crews(id,name,invite_code,zone,owner_id) VALUES(?,?,?,?,?)",id,name.strip(),code,u.get("zone"),u.get("id"));
    db.update("INSERT INTO crew_invites(code,crew_id) VALUES(?,?)",code,id);
    db.update("INSERT INTO circle_memberships(profile_id,crew_id) VALUES(?,?)",u.get("id"),id);
    db.update("UPDATE memberships SET crew_id=? WHERE profile_id=?",id,u.get("id"));
    cleanupEmptyCrews();
    return crew(auth);
  }
  @Transactional
  public Map<String,Object> join(String auth,String code) {
    var u=user(auth); String person=u.get("id").toString();
    var invites=db.queryForList("SELECT crew_id,claimed_by,consumed FROM crew_invites WHERE code=? FOR UPDATE",code.toUpperCase(Locale.ROOT).strip());
    if(invites.isEmpty()) throw new ResponseStatusException(NOT_FOUND,"Invite code not found.");
    var invite=invites.getFirst(); String target=invite.get("crew_id").toString();
    db.queryForObject("SELECT id FROM crews WHERE id=? FOR UPDATE",String.class,target);
    if(Boolean.TRUE.equals(invite.get("consumed"))) {
      if(person.equals(invite.get("claimed_by")) && isMember(person,target)) return selectCircle(auth,target);
      throw new ResponseStatusException(GONE,"This invite has already been used. Ask a member for a fresh invite.");
    }
    if(!isMember(person,target)) {
      int count=db.queryForObject("SELECT COUNT(*) FROM circle_memberships WHERE crew_id=?",Integer.class,target);
      if(count>=8) throw new ResponseStatusException(CONFLICT,"This crew is full. Small crews hold up to 8 people.");
      db.update("INSERT INTO circle_memberships(profile_id,crew_id) VALUES(?,?)",person,target);
    }
    db.update("UPDATE memberships SET crew_id=? WHERE profile_id=?",target,person);
    db.update("UPDATE crew_invites SET consumed=TRUE,claimed_by=? WHERE code=?",person,code.toUpperCase(Locale.ROOT).strip());
    String next=uuid().replace("-", "").substring(0,12).toUpperCase(Locale.ROOT);
    db.update("INSERT INTO crew_invites(code,crew_id) VALUES(?,?)",next,target);
    db.update("UPDATE crews SET invite_code=? WHERE id=?",next,target);
    cleanupEmptyCrews();return crew(auth);
  }
  public String requireCrew(String auth) {
    String id=membership(user(auth).get("id").toString());
    if(id==null) throw new ResponseStatusException(FORBIDDEN,"Join a crew to read or send crew messages.");
    return id;
  }
  private boolean isMember(String person,String circle) {return db.queryForObject("SELECT COUNT(*) FROM circle_memberships WHERE profile_id=? AND crew_id=?",Integer.class,person,circle)>0;}
  public String requireCrew(String auth,String circle) {
    if(circle==null||circle.isBlank())return requireCrew(auth);
    if(!isMember(user(auth).get("id").toString(),circle))throw new ResponseStatusException(FORBIDDEN,"You are not a member of this circle.");return circle;
  }
  public List<Map<String,Object>> circles(String auth) {return db.queryForList("SELECT c.id,c.name FROM crews c JOIN circle_memberships m ON m.crew_id=c.id WHERE m.profile_id=? ORDER BY c.name,c.id",user(auth).get("id"));}
  public Map<String,Object> selectCircle(String auth,String circle) {requireCrew(auth,circle);db.update("UPDATE memberships SET crew_id=? WHERE profile_id=?",circle,user(auth).get("id"));return crew(auth,circle);}
  public void shareUpdates(String auth,String circle,boolean enabled) {String id=requireCrew(auth,circle);db.update("UPDATE circle_memberships SET share_updates=? WHERE profile_id=? AND crew_id=?",enabled,user(auth).get("id"),id);}
  private void cleanupEmptyCrews() {
    db.update("UPDATE crews SET owner_id=(SELECT p.id FROM profiles p JOIN circle_memberships m ON m.profile_id=p.id WHERE m.crew_id=crews.id ORDER BY p.created_at,p.id LIMIT 1) WHERE owner_id IS NULL OR NOT EXISTS (SELECT 1 FROM circle_memberships m WHERE m.profile_id=crews.owner_id AND m.crew_id=crews.id)");
    db.update("DELETE FROM crews WHERE NOT EXISTS (SELECT 1 FROM circle_memberships m WHERE m.crew_id=crews.id)");
  }
  @Transactional public void leave(String auth) {leave(auth,null);}
  @Transactional public void leave(String auth,String selected) {
    String person=user(auth).get("id").toString(),circle=requireCrew(auth,selected);
    db.queryForObject("SELECT id FROM crews WHERE id=? FOR UPDATE",String.class,circle);
    db.update("DELETE FROM circle_memberships WHERE profile_id=? AND crew_id=?",person,circle);
    db.update("UPDATE memberships SET crew_id=NULL WHERE profile_id=?",person);
    cleanupEmptyCrews();
  }
  @Transactional public void deleteCrew(String auth) {deleteCrew(auth,null);}
  @Transactional public void deleteCrew(String auth,String selected) {
    String person=user(auth).get("id").toString(),id=requireCrew(auth,selected);
    String owner=db.queryForObject("SELECT owner_id FROM crews WHERE id=? FOR UPDATE",String.class,id);
    if(!person.equals(owner)) throw new ResponseStatusException(FORBIDDEN,"Only the crew owner can delete it for everyone.");
    db.update("DELETE FROM crews WHERE id=?",id);
  }
  public Map<String,Object> crew(String auth) {return crew(auth,null);}
  public Map<String,Object> crew(String auth,String selected) {
    var u=user(auth);String id=selected==null?membership(u.get("id").toString()):requireCrew(auth,selected);if(id==null)return Map.of();
    var c=db.queryForMap("SELECT id,name,invite_code,zone,owner_id FROM crews WHERE id=?",id);
    LocalDate today=LocalDate.now(clock.withZone(zone(c.get("zone").toString())));
    var members=db.queryForList("SELECT p.id,p.name,p.goal,p.photo,m.share_updates FROM profiles p JOIN circle_memberships m ON m.profile_id=p.id WHERE m.crew_id=? ORDER BY p.created_at",id);
    // One bounded weekly aggregation replaces a full-history query for every member.
    var weekly=db.queryForList("SELECT a.profile_id,COUNT(DISTINCT a.local_date) AS days FROM activities a JOIN circle_memberships m ON m.profile_id=a.profile_id WHERE m.crew_id=? AND m.share_updates=TRUE AND a.local_date>=? AND a.local_date<=? GROUP BY a.profile_id",id,Progress.weekStart(today).toString(),today.toString());
    Map<String,Integer> counts=new HashMap<>();
    for(var row:weekly)counts.put(row.get("profile_id").toString(),((Number)row.get("days")).intValue());
    int total=0,target=0;
    for(var m:members){
      int goal=((Number)m.get("goal")).intValue();int credit=Math.min(goal,counts.getOrDefault(m.get("id").toString(),0));
      m.put("credit",credit);total+=credit;if(Boolean.TRUE.equals(m.get("share_updates")))target+=goal;
    }
    // Reflections deliberately never appear in the crew feed.
    var feed=db.queryForList("SELECT a.id,p.name,a.kind,a.minutes,a.local_date,(SELECT COUNT(*) FROM cheers c WHERE c.activity_id=a.id) AS cheers FROM activities a JOIN profiles p ON a.profile_id=p.id JOIN circle_memberships m ON m.profile_id=p.id WHERE m.crew_id=? AND m.share_updates=TRUE ORDER BY a.created_at DESC LIMIT 30",id);
    var cheered=db.queryForList("SELECT c.activity_id FROM cheers c JOIN activities a ON a.id=c.activity_id JOIN circle_memberships m ON m.profile_id=a.profile_id WHERE c.profile_id=? AND m.crew_id=?",String.class,u.get("id"),id);
    for(var f:feed)f.put("cheered",cheered.contains(f.get("id").toString()));
    c.put("chatFeatures",true);c.put("sharing",db.queryForObject("SELECT share_updates FROM circle_memberships WHERE profile_id=? AND crew_id=?",Boolean.class,u.get("id"),id));c.put("canDelete",u.get("id").equals(c.get("owner_id")));c.put("members",members);c.put("feed",feed);c.put("credit",total);c.put("target",target);c.put("week_start",Progress.weekStart(today).toString());return c;
  }
  public void cheer(String auth,String activityId) {
    var u=user(auth);String crewId=membership(u.get("id").toString());
    if(crewId==null)throw new ResponseStatusException(FORBIDDEN,"Join a crew first.");
    Integer count=db.queryForObject("SELECT COUNT(*) FROM activities a JOIN circle_memberships m ON m.profile_id=a.profile_id WHERE a.id=? AND m.crew_id=?",Integer.class,activityId,crewId);
    if(count==null||count==0)throw new ResponseStatusException(NOT_FOUND,"Crew activity not found.");
    try{db.update("INSERT INTO cheers(profile_id,activity_id) VALUES(?,?)",u.get("id"),activityId);}catch(DuplicateKeyException ignored){}
  }
  @Transactional public void erase(String auth) { db.update("DELETE FROM profiles WHERE id=?",user(auth).get("id")); cleanupEmptyCrews(); }
}
