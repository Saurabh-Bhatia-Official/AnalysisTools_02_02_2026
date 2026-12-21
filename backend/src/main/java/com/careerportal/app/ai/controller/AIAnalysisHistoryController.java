package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AIAnalysisHistoryResponse;
import com.careerportal.app.ai.service.AIAnalysisHistoryService;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.util.List;

@RestController
@RequestMapping("/api/ai/analyses")
public class AIAnalysisHistoryController {

    private final AIAnalysisHistoryService analysisHistoryService;

    public AIAnalysisHistoryController(
            AIAnalysisHistoryService analysisHistoryService) {
        this.analysisHistoryService = analysisHistoryService;
    }

    @GetMapping
    public ResponseEntity<List<AIAnalysisHistoryResponse>> getHistory(
            Authentication authentication) {
        return ResponseEntity.ok(
                analysisHistoryService.getHistory(authentication.getName()));
    }

    @GetMapping("/{id}")
    public ResponseEntity<AIAnalysisHistoryResponse> getAnalysis(
            @PathVariable Long id,
            Authentication authentication) {
        return ResponseEntity.ok(
                analysisHistoryService.getAnalysis(authentication.getName(), id));
    }

    @GetMapping("/{id}/pdf")
    public ResponseEntity<byte[]> downloadPdf(
            @PathVariable Long id,
            Authentication authentication) throws IOException {
        byte[] pdf = analysisHistoryService.downloadPdf(
                authentication.getName(), id);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION,
                        "attachment; filename=AI-Resume-Analysis-" + id + ".pdf")
                .contentType(MediaType.APPLICATION_PDF)
                .contentLength(pdf.length)
                .body(pdf);
    }
}
