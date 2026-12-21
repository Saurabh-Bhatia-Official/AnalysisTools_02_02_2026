
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.GeminiAnalysisRequest;
import com.careerportal.app.ai.dto.ResumeAnalysisRequest;
import com.careerportal.app.ai.service.GeminiAIService;
import com.careerportal.app.ai.service.AIAnalysisPdfService;
import com.careerportal.app.ai.service.AIProviderSelectionService;


import jakarta.validation.Valid;

import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;

@RestController
@RequestMapping("/api/ai/gemini")
public class GeminiAIController {

    private final GeminiAIService geminiAIService;
    private final AIAnalysisPdfService pdfService;
    private final AIProviderSelectionService providerSelectionService;

    public GeminiAIController(
            GeminiAIService geminiAIService,
            AIAnalysisPdfService pdfService,
            AIProviderSelectionService providerSelectionService) {

        this.geminiAIService = geminiAIService;
        this.pdfService = pdfService;
        this.providerSelectionService = providerSelectionService;
    }

    // Existing Gemini prompt analysis
    @PostMapping("/analyze")
    public ResponseEntity<AIAnalysisResponse> analyze(
            @Valid @RequestBody GeminiAnalysisRequest request,
            Authentication authentication) {

        AIAnalysisResponse response = geminiAIService.generateAnalysis(
                authentication.getName(), request);

        return ResponseEntity.ok(response);
    }

    // Existing Gemini resume analysis
    @PostMapping("/resume/analyze")
    public ResponseEntity<AIAnalysisResponse> analyzeResume(
            @Valid @RequestBody ResumeAnalysisRequest request,
            Authentication authentication) {

        AIAnalysisResponse response = geminiAIService.analyzeResume(
                authentication.getName(), request);

        return ResponseEntity.ok(response);
    }

    // Existing PDF download
    @PostMapping("/resume/analyze/pdf")
    public ResponseEntity<byte[]> downloadResumeAnalysisPdf(
            @Valid @RequestBody ResumeAnalysisRequest request,
            Authentication authentication) throws IOException {

        AIAnalysisResponse response = geminiAIService.analyzeResume(
                authentication.getName(), request);

        byte[] pdf = pdfService.generatePdf(response);

        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION,
                        "attachment; filename=AI-Resume-Analysis.pdf")
                .contentType(MediaType.APPLICATION_PDF)
                .contentLength(pdf.length)
                .body(pdf);
    }
}
