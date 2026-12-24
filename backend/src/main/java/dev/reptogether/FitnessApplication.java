package dev.reptogether;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.servlet.config.annotation.*;
import java.time.Clock;

@SpringBootApplication
public class FitnessApplication {
  public static void main(String[] args) { SpringApplication.run(FitnessApplication.class, args); }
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
