package com.careerportal.app.ai.dto;

import java.util.List;

public record GenerateInterviewResponse(
        String interviewType,
        String jobTitle,
        String provider,
        String model,
        List<Question> questions) {

    public record Question(
            String id,
            String category,
            String question,
            List<String> keyPoints,
            String sampleApproach) {
    }
}
