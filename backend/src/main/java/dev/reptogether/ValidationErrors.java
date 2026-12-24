package dev.reptogether;

import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import java.util.Map;

@RestControllerAdvice
public class ValidationErrors {
  @ExceptionHandler(MethodArgumentNotValidException.class)
  ResponseEntity<Map<String,String>> invalid(MethodArgumentNotValidException error) {
    // Do not echo private reflection text or other rejected values in the response.
    var field=error.getBindingResult().getFieldError();
    String message=field==null?"Please check your entry.":"Please check "+field.getField()+": "+field.getDefaultMessage();
    return ResponseEntity.badRequest().body(Map.of("message",message));
  }
}
