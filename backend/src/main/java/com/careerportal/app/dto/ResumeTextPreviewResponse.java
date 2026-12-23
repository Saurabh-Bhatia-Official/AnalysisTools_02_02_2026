package com.careerportal.app.dto;

public record ResumeTextPreviewResponse(
        Long resumeId,
        String fileName,
        String fileType,
        int versionNumber,
        String text,
        int characterCount,
        boolean truncated) { }
