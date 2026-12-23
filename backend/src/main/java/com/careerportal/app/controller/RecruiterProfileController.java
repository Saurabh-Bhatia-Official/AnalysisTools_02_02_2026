package com.careerportal.app.controller;

import com.careerportal.app.dto.RecruiterProfileRequest;
import com.careerportal.app.dto.RecruiterProfileResponse;
import com.careerportal.app.service.RecruiterProfileService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/recruiter")
public class RecruiterProfileController {
    private final RecruiterProfileService service;

    public RecruiterProfileController(RecruiterProfileService service) {
        this.service = service;
    }

    @GetMapping("/profile")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<RecruiterProfileResponse> getMyProfile(Authentication authentication) {
        return ResponseEntity.ok(service.getMyProfile(authentication.getName()));
    }

    @PutMapping("/profile")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<RecruiterProfileResponse> updateMyProfile(
            @Valid @RequestBody RecruiterProfileRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(service.updateMyProfile(authentication.getName(), request));
    }

    @GetMapping("/{recruiterId}/profile")
    public ResponseEntity<RecruiterProfileResponse> getPublicProfile(
            @PathVariable Long recruiterId,
            Authentication authentication) {
        return ResponseEntity.ok(service.getPublicProfile(
                recruiterId, authentication == null ? null : authentication.getName()));
    }
}
