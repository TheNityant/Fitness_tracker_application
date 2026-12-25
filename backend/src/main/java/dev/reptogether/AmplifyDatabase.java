package dev.reptogether;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import java.sql.*;
import java.time.*;
import java.util.Properties;
import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;
import javax.sql.DataSource;
import org.springframework.context.annotation.*;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.datasource.AbstractDataSource;

/** IAM token credentials remain server-side; JDBC sessions use verified TLS. */
@Configuration
@Profile("amplify")
public class AmplifyDatabase {
  @Bean(destroyMethod="close")
  HikariDataSource dataSource(Environment env) {
    String url=env.getRequiredProperty("DB_URL");
    String branch=env.getRequiredProperty("AMPLIFY_BACKEND_BRANCH_ARN");
    if(!url.startsWith("jdbc:postgresql://") || url.contains("?") || url.contains("@"))
      throw new IllegalArgumentException("DB_URL must be a PostgreSQL JDBC URL without credentials or query parameters");
    if(!branch.matches("arn:aws:amplifygen3:[a-z0-9-]+:[0-9]{12}:app/[^/]+/environment/[^/]+/branch/[^/]+"))
      throw new IllegalArgumentException("Invalid Amplify backend branch ARN");
    var tokens=new Tokens(()->commandToken(branch),Clock.systemUTC());
    var config=new HikariConfig();
    config.setDataSource(new TokenDataSource(url,tokens));
    config.setMaximumPoolSize(env.getProperty("spring.datasource.hikari.maximum-pool-size",Integer.class,1));
    config.setMinimumIdle(0);
    config.setConnectionTimeout(30000);
    config.setValidationTimeout(3000);
    config.setMaxLifetime(120000);
    config.setInitializationFailTimeout(-1);
    return new HikariDataSource(config);
  }

  static String commandToken(String branch) {
    Process process=null;
    try {
      var builder=new ProcessBuilder("aws","amplifygen3","db","token","--branch-arn",branch,
        "--region",branch.split(":")[3],"--output","text","--query","token",
        "--cli-connect-timeout","5","--cli-read-timeout","10","--no-cli-pager");
      builder.redirectError(ProcessBuilder.Redirect.DISCARD);
      builder.environment().put("AWS_CLI_AUTO_PROMPT","off");
      process=builder.start();
      if(!process.waitFor(20,TimeUnit.SECONDS)) throw new IllegalStateException();
      String token=new String(process.getInputStream().readNBytes(32769),java.nio.charset.StandardCharsets.UTF_8).strip();
      if(process.exitValue()!=0 || token.isBlank() || token.equals("None") || token.length()>32768 || token.contains("\n"))
        throw new IllegalStateException();
      return token;
    } catch(InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("Amplify database authentication interrupted");
    } catch(Exception e) {
      // Never propagate provider output, tokens, or a credential-bearing URI.
      throw new IllegalStateException("Amplify database authentication failed; check the Lambda role and branch configuration");
    } finally { if(process!=null && process.isAlive())process.destroyForcibly(); }
  }

  static final class Tokens {
    private final Supplier<String> supplier;
    private final Clock clock;
    private String value;
    private Instant renewAt=Instant.MIN;
    Tokens(Supplier<String> supplier,Clock clock){this.supplier=supplier;this.clock=clock;}
    synchronized String get(){
      if(value==null || !clock.instant().isBefore(renewAt)) {
        String next=supplier.get();
        if(next==null || next.isBlank())throw new IllegalStateException("Missing database token");
        value=next;renewAt=clock.instant().plus(Duration.ofMinutes(45));
      }
      return value;
    }
  }

  static final class TokenDataSource extends AbstractDataSource {
    private final String url;private final Tokens tokens;
    TokenDataSource(String url,Tokens tokens){this.url=url;this.tokens=tokens;}
    @Override public Connection getConnection() throws SQLException {
      var properties=new Properties();
      properties.setProperty("user","amplify_admin");
      try {properties.setProperty("password",tokens.get());}
      catch(RuntimeException e){throw new SQLException("Amplify database authentication unavailable");}
      properties.setProperty("currentSchema","fitness");
      properties.setProperty("sslmode","verify-full");
      properties.setProperty("sslfactory","org.postgresql.ssl.DefaultJavaSSLFactory");
      properties.setProperty("connectTimeout","10");
      return DriverManager.getConnection(url,properties);
    }
    @Override public Connection getConnection(String user,String password)throws SQLException {
      throw new SQLException("Explicit database credentials are not supported in the Amplify profile");
    }
  }
}
