package dev.reptogether;

import java.time.Clock;
import java.util.HashMap;
import java.util.Map;
import java.util.Set;
import java.util.Arrays;
import java.util.stream.Collectors;
import java.io.IOException;
import org.springframework.stereotype.Component;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.filter.OncePerRequestFilter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/** Bounded per-instance protection. Deployment-wide limits still belong at the edge. */
@Component
public class WriteLimits extends OncePerRequestFilter {
  private record Bucket(long until, int used) {}
  private final Map<String,Bucket> buckets = new HashMap<>();
  private final Clock clock;
  private final int guestsPerHour, writesPerMinute;
  private final Set<String> origins;
  public WriteLimits(Clock clock,
      @Value("${app.limits.guests-per-hour:20}") int guestsPerHour,
      @Value("${app.limits.writes-per-minute:120}") int writesPerMinute,
      @Value("${app.allowed-origins}") String allowedOrigins) {
    this.clock=clock;this.guestsPerHour=Math.max(1,guestsPerHour);this.writesPerMinute=Math.max(1,writesPerMinute);
    this.origins=Arrays.stream(allowedOrigins.split(",")).map(String::strip).collect(Collectors.toSet());
  }
  synchronized long retryAfter(String key, int limit, long windowMs) {
    long now=clock.millis();buckets.entrySet().removeIf(e->e.getValue().until()<=now);
    Bucket b=buckets.get(key);
    if(b==null){
      if(buckets.size()>=4096)return 60;
      buckets.put(key,new Bucket(now+windowMs,1));return 0;
    }
    if(b.used()>=limit)return Math.max(1,(b.until()-now+999)/1000);
    buckets.put(key,new Bucket(b.until(),b.used()+1));return 0;
  }
  @Override protected void doFilterInternal(HttpServletRequest request,HttpServletResponse response,FilterChain chain) throws ServletException,IOException {
    String method=request.getMethod(),path=request.getRequestURI();
    if(!path.startsWith("/api/") || !(method.equals("POST")||method.equals("PUT")||method.equals("DELETE"))) {
      chain.doFilter(request,response);return;
    }
    // Never trust a caller-supplied X-Forwarded-For header as an identity.
    String ip=request.getRemoteAddr();
    long retry=retryAfter("writes:"+ip,writesPerMinute,60_000);
    if(retry==0 && path.equals("/api/guests") && method.equals("POST"))retry=retryAfter("guests:"+ip,guestsPerHour,3_600_000);
    if(retry>0){
      String origin=request.getHeader("Origin");
      if(origins.contains(origin)) {
        response.setHeader("Access-Control-Allow-Origin",origin);response.setHeader("Vary","Origin");
        response.setHeader("Access-Control-Expose-Headers","Retry-After");
      }
      response.setStatus(429);response.setContentType("application/json");response.setHeader("Retry-After",Long.toString(retry));
      response.getWriter().write("{\"message\":\"A little breather. Too many requests; please retry shortly.\"}");return;
    }
    chain.doFilter(request,response);
  }
}
