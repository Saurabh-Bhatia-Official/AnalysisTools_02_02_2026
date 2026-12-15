
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.AIResumeAnalysisRequest;
import com.careerportal.app.ai.service.AIProviderSelectionService;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/ai")
public class AIAnalysisController {

    private final AIProviderSelectionService providerSelectionService;

    public AIAnalysisController(
            AIProviderSelectionService providerSelectionService) {
        this.providerSelectionService = providerSelectionService;
    }

    @PostMapping("/resume/analyze")
    public ResponseEntity<AIAnalysisResponse> analyzeResume(
            @Valid @RequestBody AIResumeAnalysisRequest request,
            Authentication authentication) {

        AIAnalysisResponse response =
                providerSelectionService.analyzeResume(
                        authentication.getName(), request);

        return ResponseEntity.ok(response);
    }
}
