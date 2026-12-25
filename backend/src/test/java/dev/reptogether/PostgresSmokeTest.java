package dev.reptogether;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import static org.assertj.core.api.Assertions.*;

/** CI also applies the production migration to real PostgreSQL, independently of H2 tests. */
@SpringBootTest
@EnabledIfEnvironmentVariable(named="RUN_POSTGRES_TESTS", matches="true")
class PostgresSmokeTest {
  @Autowired FitnessStore store;
  @Test void migrationsAndGuestIdentityWorkOnPostgres() {
    var p=new FitnessController.Profile("Postgres visitor",3,10,"Walk","UTC");
    String token="Bearer "+store.guest(p).get("token");
    assertThat(store.user(token).get("name")).isEqualTo("Postgres visitor");
    assertThat(store.history(token)).isEmpty();
    assertThat(store.createCrew(token,"Postgres crew").get("canDelete")).isEqualTo(true);
    store.deleteCrew(token);assertThat(store.crew(token)).isEmpty();
    store.erase(token);
  }
}
