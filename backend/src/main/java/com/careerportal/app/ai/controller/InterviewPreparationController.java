
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.GenerateInterviewRequest;
import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.service.InterviewPreparationService;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/ai/interview")
public class InterviewPreparationController {

    private final InterviewPreparationService interviewService;

    public InterviewPreparationController(
            InterviewPreparationService interviewService) {
        this.interviewService = interviewService;
    }

    @PostMapping("/generate")
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<AIAnalysisResponse> generateQuestions(
            @Valid @RequestBody GenerateInterviewRequest request,
            Authentication authentication) {

        AIAnalysisResponse response =
                interviewService.generateQuestions(
                        authentication.getName(),
                        request);

        return ResponseEntity.ok(response);
    }
}
