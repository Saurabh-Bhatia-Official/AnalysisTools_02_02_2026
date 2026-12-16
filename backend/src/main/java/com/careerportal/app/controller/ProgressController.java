package com.careerportal.app.controller;

import com.careerportal.app.dto.ProgressSnapshotResponse;
import com.careerportal.app.service.ProgressTrackingService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;

@RestController
@RequestMapping("/api/progress")
public class ProgressController {

    private final ProgressTrackingService progressTrackingService;

    public ProgressController(ProgressTrackingService progressTrackingService) {
        this.progressTrackingService = progressTrackingService;
    }

    @GetMapping
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<ProgressSnapshotResponse> getMyProgress(
            Authentication authentication) throws IOException {
        return ResponseEntity.ok(
                progressTrackingService.getProgress(authentication.getName()));
    }
}
