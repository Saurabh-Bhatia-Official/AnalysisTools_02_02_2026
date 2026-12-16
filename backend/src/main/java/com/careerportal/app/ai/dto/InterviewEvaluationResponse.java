package com.careerportal.app.ai.dto;

import java.time.LocalDateTime;
import java.util.List;

public record InterviewEvaluationResponse(
        Long id,
        String questionPrompt,
        String userAnswer,
        double clarityScore,
        double relevanceScore,
        String feedback,
        List<String> suggestions,
        LocalDateTime submittedAt,
        String provider,
        String model,
        String targetRole) {
}
