package com.careerportal.app.ai.dto;

import java.time.LocalDateTime;

public record AIAnalysisHistoryResponse(
        Long id,
        Long resumeId,
        String resumeFileName,
        LocalDateTime analyzedAt,
        String provider,
        String model,
        String result) {
}
