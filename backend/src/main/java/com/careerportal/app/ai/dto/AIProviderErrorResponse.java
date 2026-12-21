package com.careerportal.app.ai.dto;

public record AIProviderErrorResponse(
        String provider,
        int providerStatusCode,
        boolean retryable,
        String message) {
}
