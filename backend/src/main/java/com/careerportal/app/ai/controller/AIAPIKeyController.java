
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AddAPIKeyRequest;
import com.careerportal.app.ai.dto.APIKeyResponse;
import com.careerportal.app.ai.dto.UpdateAPIKeyRequest;
import com.careerportal.app.ai.service.AIAPIKeyService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/ai/keys")
public class AIAPIKeyController {

    private final AIAPIKeyService apiKeyService;

    public AIAPIKeyController(AIAPIKeyService apiKeyService) {
        this.apiKeyService = apiKeyService;
    }

    // Add API Key
    @PostMapping
    public ResponseEntity<APIKeyResponse> addAPIKey(
            @Valid @RequestBody AddAPIKeyRequest request,
            Authentication authentication) {

        APIKeyResponse response = apiKeyService.addAPIKey(
                authentication.getName(), request);

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    // Get all API Keys
    @GetMapping
    public ResponseEntity<List<APIKeyResponse>> getAllAPIKeys(
            Authentication authentication) {

        return ResponseEntity.ok(
                apiKeyService.getAllAPIKeys(authentication.getName()));
    }

    // Update API Key
    @PutMapping("/{id}")
    public ResponseEntity<APIKeyResponse> updateAPIKey(
            @PathVariable Long id,
            @Valid @RequestBody UpdateAPIKeyRequest request,
            Authentication authentication) {

        return ResponseEntity.ok(
                apiKeyService.updateAPIKey(
                        authentication.getName(), id, request));
    }

    // Activate API Key
    @PatchMapping("/{id}/activate")
    public ResponseEntity<APIKeyResponse> activateAPIKey(
            @PathVariable Long id,
            Authentication authentication) {

        return ResponseEntity.ok(
                apiKeyService.activateAPIKey(
                        authentication.getName(), id));
    }

    // Deactivate API Key
    @PatchMapping("/{id}/deactivate")
    public ResponseEntity<APIKeyResponse> deactivateAPIKey(
            @PathVariable Long id,
            Authentication authentication) {

        return ResponseEntity.ok(
                apiKeyService.deactivateAPIKey(
                        authentication.getName(), id));
    }

    // Delete API Key
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteAPIKey(
            @PathVariable Long id,
            Authentication authentication) {

        apiKeyService.deleteAPIKey(authentication.getName(), id);

        return ResponseEntity.noContent().build();
    }
}
