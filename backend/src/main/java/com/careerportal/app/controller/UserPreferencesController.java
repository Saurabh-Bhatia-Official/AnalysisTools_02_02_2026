package com.careerportal.app.controller;

import com.careerportal.app.dto.UserPreferencesDto;
import com.careerportal.app.service.UserPreferencesService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/preferences")
public class UserPreferencesController {
    private final UserPreferencesService service;

    public UserPreferencesController(UserPreferencesService service) {
        this.service = service;
    }

    @GetMapping
    public ResponseEntity<UserPreferencesDto> getPreferences(Authentication authentication) {
        return ResponseEntity.ok(service.getForUser(authentication.getName()));
    }

    @PutMapping
    public ResponseEntity<UserPreferencesDto> updatePreferences(
            @RequestBody UserPreferencesDto request,
            Authentication authentication) {
        return ResponseEntity.ok(service.updateForUser(authentication.getName(), request));
    }
}
