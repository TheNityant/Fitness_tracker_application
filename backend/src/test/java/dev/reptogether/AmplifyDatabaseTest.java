package dev.reptogether;
import org.junit.jupiter.api.Test;
import java.time.*;
import java.util.concurrent.atomic.AtomicInteger;
import static org.junit.jupiter.api.Assertions.*;
class AmplifyDatabaseTest {
  static class MutableClock extends Clock {
    Instant now=Instant.parse("2026-12-25T00:00:00Z");
    public ZoneId getZone(){return ZoneOffset.UTC;}
    public Clock withZone(ZoneId zone){return this;}
    public Instant instant(){return now;}
  }
  @Test void reusesTokenThenRenewsAfterFreeze() {
    var clock=new MutableClock();var calls=new AtomicInteger();
    var tokens=new AmplifyDatabase.Tokens(()->"token-"+calls.incrementAndGet(),clock);
    assertEquals("token-1",tokens.get());assertEquals("token-1",tokens.get());
    clock.now=clock.now.plusSeconds(3600);
    assertEquals("token-2",tokens.get());assertEquals(2,calls.get());
  }
  @Test void failedRenewalDoesNotReturnExpiredCredential() {
    var clock=new MutableClock();var calls=new AtomicInteger();
    var tokens=new AmplifyDatabase.Tokens(()->{if(calls.incrementAndGet()>1)throw new IllegalStateException("unavailable");return "first";},clock);
    assertEquals("first",tokens.get());clock.now=clock.now.plusSeconds(3600);
    assertThrows(IllegalStateException.class,tokens::get);
    assertThrows(IllegalStateException.class,tokens::get);
  }
}
