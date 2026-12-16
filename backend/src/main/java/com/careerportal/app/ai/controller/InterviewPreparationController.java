
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.EvaluateInterviewAnswerRequest;
import com.careerportal.app.ai.dto.GenerateInterviewRequest;
import com.careerportal.app.ai.dto.GenerateInterviewResponse;
import com.careerportal.app.ai.dto.InterviewEvaluationResponse;
import com.careerportal.app.ai.service.InterviewPreparationService;

import jakarta.validation.Valid;

import java.util.List;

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
    public ResponseEntity<GenerateInterviewResponse> generateQuestions(
            @Valid @RequestBody GenerateInterviewRequest request,
            Authentication authentication) {

        GenerateInterviewResponse response =
                interviewService.generateQuestions(
                        authentication.getName(),
                        request);

        return ResponseEntity.ok(response);
    }

    @PostMapping("/evaluate")
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<InterviewEvaluationResponse> evaluateAnswer(
            @Valid @RequestBody EvaluateInterviewAnswerRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(interviewService.evaluateAnswer(
                authentication.getName(), request));
    }

    @GetMapping("/history")
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<List<InterviewEvaluationResponse>> getHistory(
            Authentication authentication) {
        return ResponseEntity.ok(
                interviewService.getHistory(authentication.getName()));
    }
}
