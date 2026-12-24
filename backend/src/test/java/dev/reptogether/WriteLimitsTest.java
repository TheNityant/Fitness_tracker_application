package dev.reptogether;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.mock.web.MockFilterChain;
import java.time.*;
import static org.assertj.core.api.Assertions.*;

class WriteLimitsTest {
  static class MutableClock extends Clock {
    Instant now=Instant.parse("2026-12-24T00:00:00Z");
    public ZoneId getZone(){return ZoneOffset.UTC;}
    public Clock withZone(ZoneId zone){return this;}
    public Instant instant(){return now;}
  }
  @Test void windowsResetAndOtherClientsRemainIndependent() {
    var clock=new MutableClock();var limits=new WriteLimits(clock,1,2,"http://localhost:5300");
    assertThat(limits.retryAfter("a",1,60_000)).isZero();
    assertThat(limits.retryAfter("a",1,60_000)).isEqualTo(60);
    assertThat(limits.retryAfter("b",1,60_000)).isZero();
    clock.now=clock.now.plusSeconds(60);
    assertThat(limits.retryAfter("a",1,60_000)).isZero();
  }
  @Test void guestLimitReturnsReadableCorsErrorAndRetryAfter() throws Exception {
    var limits=new WriteLimits(Clock.systemUTC(),1,100,"http://localhost:5300");
    var first=new MockHttpServletRequest("POST","/api/guests");first.setRemoteAddr("127.0.0.1");
    limits.doFilter(first,new MockHttpServletResponse(),new MockFilterChain());
    var second=new MockHttpServletRequest("POST","/api/guests");second.setRemoteAddr("127.0.0.1");second.addHeader("Origin","http://localhost:5300");
    var response=new MockHttpServletResponse();limits.doFilter(second,response,new MockFilterChain());
    assertThat(response.getStatus()).isEqualTo(429);
    assertThat(response.getHeader("Retry-After")).isNotBlank();
    assertThat(response.getHeader("Access-Control-Allow-Origin")).isEqualTo("http://localhost:5300");
    assertThat(response.getContentAsString()).contains("breather");
  }
}
