package dev.reptogether;
import org.junit.jupiter.api.Test;
import org.flywaydb.core.Flyway;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.assertj.core.api.Assertions.*;
class LegacyCrewMigrationTest {
  @Test void legacyCrewGetsItsEarliestMemberAsOwnerWithoutLosingMembership() {
    var source=new DriverManagerDataSource("jdbc:h2:mem:legacy_crew;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1","sa","");
    Flyway.configure().dataSource(source).target("6").load().migrate();
    var db=new JdbcTemplate(source);
    for(var id:new String[]{"first","second"}) {
      db.update("INSERT INTO profiles(id,token_hash,name,goal,minutes,kind,zone,created_at) VALUES(?,?,?,?,?,?,?,?)",id,id+"-hash",id,3,10,"Walk","UTC",id.equals("first")?"2026-12-24T00:00:00Z":"2026-12-24T01:00:00Z");
    }
    db.update("INSERT INTO crews(id,name,invite_code,zone) VALUES('old-crew','Legacy','OLDINVITE123','UTC')");
    db.update("INSERT INTO memberships(profile_id,crew_id) VALUES('first','old-crew'),('second','old-crew')");
    Flyway.configure().dataSource(source).load().migrate();
    assertThat(db.queryForObject("SELECT owner_id FROM crews WHERE id='old-crew'",String.class)).isEqualTo("first");
    assertThat(db.queryForObject("SELECT COUNT(*) FROM memberships WHERE crew_id='old-crew'",Integer.class)).isEqualTo(2);
    assertThat(db.queryForObject("SELECT COUNT(*) FROM circle_memberships WHERE crew_id='old-crew'",Integer.class)).isEqualTo(2);
    assertThat(db.queryForObject("SELECT photo FROM profiles WHERE id='first'",String.class)).isEmpty();
  }
}
