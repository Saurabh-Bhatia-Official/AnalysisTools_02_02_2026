package com.careerportal.app.dto;

import com.careerportal.app.model.Application;

import java.time.LocalDateTime;

public record ApplicationResponse(
        Long id,
        String status,
        LocalDateTime appliedAt,
        Long resumeId,
        Long analysisId,
        JobResponse job) {

    public ApplicationResponse(Long id, String status, LocalDateTime appliedAt,
            Long resumeId, JobResponse job) {
        this(id, status, appliedAt, resumeId, null, job);
    }

    public static ApplicationResponse from(
            Application application,
            JobResponse job) {
        return new ApplicationResponse(
                application.getId(),
                application.getStatus().name(),
                application.getAppliedAt(),
                application.getResumeId(),
                application.getAnalysisId(),
                job);
    }
}
