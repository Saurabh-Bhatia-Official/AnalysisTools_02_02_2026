package com.careerportal.app.controller;

import com.careerportal.app.dto.EndorsementRequest;
import com.careerportal.app.dto.EndorsementResponse;
import com.careerportal.app.service.EndorsementService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/endorsements")
public class EndorsementController {
    private final EndorsementService service;

    public EndorsementController(EndorsementService service) {
        this.service = service;
    }

    @PostMapping
    public ResponseEntity<EndorsementResponse> submit(
            @Valid @RequestBody EndorsementRequest request,
            Authentication authentication) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.submit(authentication.getName(), request));
    }

    @GetMapping("/me")
    public ResponseEntity<List<EndorsementResponse>> mine(Authentication authentication) {
        return ResponseEntity.ok(service.listMine(authentication.getName()));
    }

    @GetMapping("/candidate/{candidateId}")
    public ResponseEntity<List<EndorsementResponse>> forCandidate(@PathVariable Long candidateId) {
        return ResponseEntity.ok(service.listForCandidate(candidateId));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id, Authentication authentication) {
        service.delete(id, authentication.getName());
        return ResponseEntity.noContent().build();
    }
}
