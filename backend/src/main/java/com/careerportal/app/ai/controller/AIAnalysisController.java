
package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AIResumeAnalysisRequest;
import com.careerportal.app.ai.dto.AIAnalysisHistoryResponse;
import com.careerportal.app.ai.dto.AIProviderErrorResponse;
import com.careerportal.app.ai.service.AIAnalysisHistoryService;
import com.careerportal.app.dto.ApiErrorResponse;

import jakarta.validation.Valid;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/ai")
public class AIAnalysisController {

    private static final Pattern PROVIDER_FAILURE_REASON = Pattern.compile(
            "^(Gemini|OpenAI|Claude|Groq|Ollama) API returned HTTP (\\d{3})$",
            Pattern.CASE_INSENSITIVE);

    private final AIAnalysisHistoryService analysisHistoryService;

    public AIAnalysisController(
            AIAnalysisHistoryService analysisHistoryService) {
        this.analysisHistoryService = analysisHistoryService;
    }

    @PostMapping("/resume/analyze")
    public ResponseEntity<AIAnalysisHistoryResponse> analyzeResume(
            @Valid @RequestBody AIResumeAnalysisRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(analysisHistoryService.analyzeResume(
                authentication.getName(), request));
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<?> handleProviderFailure(
            ResponseStatusException exception) {
        if (exception.getStatusCode() != HttpStatus.BAD_GATEWAY
                || exception.getReason() == null) {
            return standardError(exception);
        }

        Matcher match = PROVIDER_FAILURE_REASON.matcher(exception.getReason());
        if (!match.matches()) {
            return standardError(exception);
        }

        int providerStatusCode = Integer.parseInt(match.group(2));
        boolean retryable = providerStatusCode == 429 || providerStatusCode == 500
                || providerStatusCode == 502 || providerStatusCode == 503;
        return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                .body(new AIProviderErrorResponse(
                        match.group(1),
                        providerStatusCode,
                        retryable,
                        exception.getReason()));
    }

    private ResponseEntity<ApiErrorResponse> standardError(
            ResponseStatusException exception) {
        HttpStatus status = HttpStatus.resolve(exception.getStatusCode().value());
        String error = status == null ? "Request failed" : status.getReasonPhrase();
        String message = exception.getStatusCode().is5xxServerError()
                ? "The server could not complete the request."
                : exception.getReason() == null ? error : exception.getReason();
        return ResponseEntity.status(exception.getStatusCode())
                .body(new ApiErrorResponse(
                        exception.getStatusCode().value(),
                        error,
                        message));
    }
}
