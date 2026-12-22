package com.careerportal.app.dto;

import com.careerportal.app.model.JobAlert;
import java.time.LocalDateTime;
import java.util.Set;

public record JobAlertResponse(Long id, String name, String keywords, String jobTitle,
        String location, String jobType, String experienceLevel, Set<String> skills,
        boolean active, LocalDateTime createdAt, LocalDateTime updatedAt) {
    public static JobAlertResponse from(JobAlert alert) {
        return new JobAlertResponse(alert.getId(), alert.getName(), alert.getKeywords(),
                alert.getJobTitle(), alert.getLocation(), alert.getJobType(),
                alert.getExperienceLevel(), Set.copyOf(alert.getSkills()), alert.isActive(),
                alert.getCreatedAt(), alert.getUpdatedAt());
    }
}
