package com.careerportal.app.dto;

import com.careerportal.app.model.ResumeVersionPin;
import java.time.LocalDateTime;

public record ResumeVersionPinResponse(
        Long id,
        Long resumeId,
        int versionNumber,
        String label,
        String fileNameSnapshot,
        LocalDateTime pinnedAt) {

    public static ResumeVersionPinResponse from(ResumeVersionPin pin) {
        return new ResumeVersionPinResponse(
                pin.getId(),
                pin.getResume().getId(),
                pin.getVersionNumber(),
                pin.getLabel(),
                pin.getFileNameSnapshot(),
                pin.getPinnedAt());
    }
}
