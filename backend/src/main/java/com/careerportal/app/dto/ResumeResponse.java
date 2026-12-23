package com.careerportal.app.dto;

import com.careerportal.app.model.Resume;

import java.time.LocalDateTime;
import java.util.Locale;

public record ResumeResponse(
        Long id,
        String fileName,
        Long fileSizeBytes,
        String fileType,
        LocalDateTime uploadedAt,
        int versionNumber,
        boolean defaultResume,
        Long supersedesResumeId) {

    public static ResumeResponse from(Resume resume) {
        String fileName = resume.getOriginalFileName();
        int extensionIndex = fileName == null ? -1 : fileName.lastIndexOf('.');
        String fileType = extensionIndex < 0
                ? ""
                : fileName.substring(extensionIndex + 1).toLowerCase(Locale.ROOT);

        return new ResumeResponse(
                resume.getId(),
                fileName,
                resume.getFileSize(),
                fileType,
                resume.getUploadedAt(),
                resume.getVersionNumber(),
                resume.isDefaultResume(),
                resume.getSupersedesResumeId());
    }
}
