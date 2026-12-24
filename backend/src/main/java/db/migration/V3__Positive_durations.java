package db.migration;
import org.flywaydb.core.api.migration.BaseJavaMigration;
import org.flywaydb.core.api.migration.Context;
import java.util.*;
public class V3__Positive_durations extends BaseJavaMigration {
  @Override public void migrate(Context context) throws Exception {
    var connection=context.getConnection();
    var constraints=new ArrayList<String[]>();
    try(var statement=connection.createStatement(); var rows=statement.executeQuery("SELECT t.table_name,t.constraint_name,c.check_clause FROM information_schema.table_constraints t JOIN information_schema.check_constraints c ON t.constraint_name=c.constraint_name AND t.constraint_schema=c.constraint_schema WHERE LOWER(t.table_name) IN ('profiles','activities') AND t.constraint_type='CHECK'")) {
      while(rows.next()) if(rows.getString(3).toLowerCase(Locale.ROOT).contains("minutes") && !rows.getString(3).toLowerCase(Locale.ROOT).contains("not null")) constraints.add(new String[]{rows.getString(1),rows.getString(2)});
    }
    try(var statement=connection.createStatement()) {
      for(var item:constraints) statement.execute("ALTER TABLE \""+item[0].replace("\"","\"\"")+"\" DROP CONSTRAINT \""+item[1].replace("\"","\"\"")+"\"");
      statement.execute("ALTER TABLE profiles ADD CONSTRAINT profile_positive_minutes CHECK (minutes >= 1)");
      statement.execute("ALTER TABLE activities ADD CONSTRAINT activity_positive_minutes CHECK (minutes >= 1)");
    }
  }
}
