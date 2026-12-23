package com.careerportal.app.dto;

import jakarta.validation.constraints.Positive;

public record ApplyRequest(@Positive Long resumeId, @Positive Long analysisId) {
    public ApplyRequest(Long resumeId) { this(resumeId, null); }
}
