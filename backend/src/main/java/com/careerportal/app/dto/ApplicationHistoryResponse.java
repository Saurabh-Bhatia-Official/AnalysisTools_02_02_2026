package com.careerportal.app.dto;

import com.careerportal.app.model.ApplicationStatusHistory;

import java.time.LocalDateTime;

public record ApplicationHistoryResponse(
        Long id,
        Long applicationId,
        String previousStatus,
        String newStatus,
        Long changedByUserId,
        String changedByName,
        String changedByRole,
        LocalDateTime changedAt,
        Long resumeVersionId,
        LocalDateTime resumeUploadedAt) {

    public static ApplicationHistoryResponse from(ApplicationStatusHistory history) {
        return new ApplicationHistoryResponse(
                history.getId(),
                history.getApplication().getId(),
                history.getPreviousStatus() == null
                        ? null
                        : history.getPreviousStatus().name(),
                history.getNewStatus().name(),
                history.getChangedBy().getId(),
                history.getChangedBy().getName(),
                history.getChangedBy().getRole().name(),
                history.getChangedAt(),
                history.getResumeVersionId(),
                history.getResumeUploadedAt());
    }
}
