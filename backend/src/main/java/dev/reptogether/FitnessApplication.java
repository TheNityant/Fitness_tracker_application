package dev.reptogether;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.servlet.config.annotation.*;
import java.time.Clock;

@SpringBootApplication
public class FitnessApplication {
  public static void main(String[] args) {
    boolean migrate=java.util.Arrays.asList(args).contains("--migrate-only");
    if(migrate) {
      String url=System.getenv("DB_URL");
      if(url==null || !url.startsWith("jdbc:postgresql://")) throw new IllegalArgumentException("Migration-only mode requires an explicit PostgreSQL DB_URL.");
      var options=new java.util.ArrayList<String>();
      for(String arg:args)if(!arg.equals("--migrate-only"))options.add(arg);
      options.add("--spring.main.web-application-type=none");options.add("--spring.flyway.enabled=true");
      options.add("--spring.datasource.hikari.maximum-pool-size=2");
      try(var context=SpringApplication.run(FitnessApplication.class,options.toArray(String[]::new))) {
        context.getBean(FitnessStore.class).ready();
      }
    } else SpringApplication.run(FitnessApplication.class,args);
  }
  @Bean Clock clock() { return Clock.systemUTC(); }
  @Bean WebMvcConfigurer cors(@Value("${app.allowed-origins}") String origins) {
    return new WebMvcConfigurer() {
      @Override public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/api/**").allowedOrigins(origins.split(","))
          .allowedMethods("GET", "POST", "PUT", "DELETE", "OPTIONS")
          .allowedHeaders("Authorization", "Content-Type").maxAge(3600);
      }
    };
  }
}
