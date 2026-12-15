
package com.careerportal.app.controller;

import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeAnalysisService;
import com.careerportal.app.service.ResumeAnalysisService.ResumeAnalysisResult;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;

@RestController
@RequestMapping("/api/resumes")
public class ResumeAnalysisController {

    private final ResumeAnalysisService resumeAnalysisService;
    private final UserRepository userRepository;

    public ResumeAnalysisController(
            ResumeAnalysisService resumeAnalysisService,
            UserRepository userRepository) {

        this.resumeAnalysisService = resumeAnalysisService;
        this.userRepository = userRepository;
    }

    @GetMapping("/{resumeId}/analyze")
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<ResumeAnalysisResult> analyzeResume(
            @PathVariable Long resumeId,
            Authentication authentication) throws IOException {

        User candidate = userRepository
                .findByEmail(authentication.getName())
                .orElseThrow(() ->
                        new RuntimeException("Candidate not found."));

        ResumeAnalysisResult result =
                resumeAnalysisService.analyzeResume(
                        resumeId,
                        candidate.getId()
                );

        return ResponseEntity.ok(result);
    }
}
