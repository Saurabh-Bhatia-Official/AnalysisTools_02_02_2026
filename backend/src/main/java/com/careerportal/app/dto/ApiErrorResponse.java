package com.careerportal.app.dto;

public record ApiErrorResponse(
        int status,
        String error,
        String message) {
}
