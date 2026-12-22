package com.careerportal.app.dto;

public record ResetAuthorizationResponse(
        String message,
        String resetToken,
        long expiresInSeconds) {
}
