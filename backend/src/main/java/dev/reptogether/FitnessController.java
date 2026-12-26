package dev.reptogether;

import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.*;

@RestController
@RequestMapping("/api")
public class FitnessController {
  public record Profile(@NotBlank @Size(max=40) String name,@Min(1) @Max(7) int goal,
      @Min(1) int minutes,@NotBlank @Size(max=20) String kind,@NotBlank @Size(max=80) String zone) {}
  public record Activity(@NotBlank @Pattern(regexp="[A-Za-z0-9_-]{1,80}") String clientId,
      @NotBlank String kind,@Min(1) int minutes,@NotBlank String localDate,
      @NotNull @Size(max=10000) String reflection,@NotBlank String source) {}
  public record Photo(@NotNull @Size(max=120000) String photo) {}
  public record Note(@NotNull @Size(max=10000) String reflection) {}
  public record Name(@NotBlank @Size(max=40) String name) {}
  public record Invite(@NotBlank @Size(max=12) String code) {}
  private final FitnessStore store;
  public FitnessController(FitnessStore store){this.store=store;}
  @GetMapping("/health") Map<String,String> health(){return Map.of("status","ok","app","RepTogether");}
  @GetMapping("/ready") Map<String,String> ready(){store.ready();return Map.of("status","ok","app","RepTogether");}
  @PostMapping("/guests") Map<String,Object> guest(@Valid @RequestBody Profile p){return store.guest(p);}
  @GetMapping("/me") Map<String,Object> me(@RequestHeader(value="Authorization",required=false) String a){return store.user(a);}
  @PutMapping("/me") Map<String,Object> profile(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Profile p){return store.profile(a,p);}
  @PutMapping("/me/photo") Map<String,Object> photo(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Photo p){return store.photo(a,p.photo());}
  @DeleteMapping("/me") ResponseEntity<Void> erase(@RequestHeader(value="Authorization",required=false) String a){store.erase(a);return ResponseEntity.noContent().build();}
  @GetMapping("/activities") List<Map<String,Object>> history(@RequestHeader(value="Authorization",required=false) String a){return store.history(a);}
  @PostMapping("/activities") Map<String,Object> log(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Activity x){return store.log(a,x);}
  @PutMapping("/activities/{id}/reflection") ResponseEntity<Void> reflect(@RequestHeader(value="Authorization",required=false) String a,@PathVariable String id,@Valid @RequestBody Note n){store.reflect(a,id,n.reflection());return ResponseEntity.noContent().build();}
  @DeleteMapping("/activities/{id}") ResponseEntity<Void> delete(@RequestHeader(value="Authorization",required=false) String a,@PathVariable String id){store.delete(a,id);return ResponseEntity.noContent().build();}
  public record Circle(@NotBlank String id) {}
  @GetMapping("/circles") List<Map<String,Object>> circles(@RequestHeader(value="Authorization",required=false) String a){return store.circles(a);}
  @PutMapping("/crew/active") Map<String,Object> select(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Circle c){return store.selectCircle(a,c.id());}
  @GetMapping("/crew") Map<String,Object> crew(@RequestHeader(value="Authorization",required=false) String a,@RequestParam(required=false) String circle){return store.crew(a,circle);}
  @PostMapping("/crew") Map<String,Object> createCrew(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Name n){return store.createCrew(a,n.name());}
  @PostMapping("/crew/join") Map<String,Object> join(@RequestHeader(value="Authorization",required=false) String a,@Valid @RequestBody Invite i){return store.join(a,i.code());}
  @DeleteMapping("/crew") ResponseEntity<Void> leave(@RequestHeader(value="Authorization",required=false) String a,@RequestParam(required=false) String circle){store.leave(a,circle);return ResponseEntity.noContent().build();}
  @DeleteMapping("/crew/all") ResponseEntity<Void> deleteCrew(@RequestHeader(value="Authorization",required=false) String a,@RequestParam(required=false) String circle){store.deleteCrew(a,circle);return ResponseEntity.noContent().build();}
  @PostMapping("/crew/cheers/{id}") ResponseEntity<Void> cheer(@RequestHeader(value="Authorization",required=false) String a,@PathVariable String id){store.cheer(a,id);return ResponseEntity.noContent().build();}
}
