package com.careerportal.app.dto;

import com.careerportal.app.model.Application;

import java.time.LocalDateTime;

public record AdminApplicationResponse(
        Long id,
        String status,
        LocalDateTime appliedAt,
        Long resumeId,
        String candidateName,
        String candidateEmail,
        JobResponse job) {

    public static AdminApplicationResponse from(
            Application application,
            JobResponse job) {
        return new AdminApplicationResponse(
                application.getId(),
                application.getStatus().name(),
                application.getAppliedAt(),
                application.getResumeId(),
                application.getCandidate().getName(),
                application.getCandidate().getEmail(),
                job);
    }
}
