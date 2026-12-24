package dev.reptogether;
import org.junit.jupiter.api.Test;
import org.flywaydb.core.Flyway;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.assertj.core.api.Assertions.*;
class LegacyCompanionMigrationTest {
  @Test void anExistingConversationSurvivesPersonaUpgradeAndDeletesWithItsGuest() {
    var source=new DriverManagerDataSource("jdbc:h2:mem:legacy_companion;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1","sa","");
    Flyway.configure().dataSource(source).target("4").load().migrate();
    var db=new JdbcTemplate(source);
    db.update("INSERT INTO profiles(id,token_hash,name,goal,minutes,kind,zone,created_at) VALUES(?,?,?,?,?,?,?,?,?)","legacy-person","fixture-hash","Legacy visitor",3,10,"Walk","UTC","2026-12-24T00:00:00Z");
    db.update("INSERT INTO companion_preferences(profile_id,enabled) VALUES(?,TRUE)","legacy-person");
    db.update("INSERT INTO companion_turns(id,profile_id,question,answer,created_at) VALUES(?,?,?,?,?)","old-turn","legacy-person","Earlier question","Earlier reply","2026-12-24T00:00:01Z");
    Flyway.configure().dataSource(source).load().migrate();
    assertThat(db.queryForObject("SELECT enabled FROM companion_conversations WHERE conversation_id=?",Boolean.class,"legacy-person:move")).isTrue();
    assertThat(db.queryForObject("SELECT question FROM companion_messages WHERE conversation_id=?",String.class,"legacy-person:move")).isEqualTo("Earlier question");
    assertThat(db.queryForObject("SELECT COUNT(*) FROM companion_conversations WHERE persona='rest'",Integer.class)).isZero();
    db.update("DELETE FROM profiles WHERE id=?","legacy-person");
    assertThat(db.queryForObject("SELECT COUNT(*) FROM companion_messages",Integer.class)).isZero();
  }
}
