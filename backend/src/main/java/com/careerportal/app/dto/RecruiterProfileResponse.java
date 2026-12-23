package com.careerportal.app.dto;

import com.careerportal.app.model.RecruiterProfileDetails;
import com.careerportal.app.model.User;
import java.time.LocalDateTime;

public record RecruiterProfileResponse(
        Long id,
        String fullName,
        String email,
        String role,
        String companyName,
        String title,
        String department,
        String location,
        String website,
        String phone,
        String bio,
        long jobsPosted,
        LocalDateTime updatedAt) {

    public static RecruiterProfileResponse from(
            User user, RecruiterProfileDetails details, long jobsPosted, boolean includeContact) {
        return new RecruiterProfileResponse(
                user.getId(),
                user.getName(),
                includeContact ? user.getEmail() : null,
                user.getRole().name(),
                details == null ? null : details.getCompanyName(),
                details == null ? null : details.getTitle(),
                details == null ? null : details.getDepartment(),
                details == null ? null : details.getLocation(),
                details == null ? null : details.getWebsite(),
                includeContact && details != null ? details.getPhone() : null,
                details == null ? null : details.getBio(),
                jobsPosted,
                details == null ? null : details.getUpdatedAt());
    }
}
