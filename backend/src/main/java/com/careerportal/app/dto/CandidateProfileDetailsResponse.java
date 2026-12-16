package com.careerportal.app.dto;

import java.time.LocalDateTime;
import java.util.List;

public record CandidateProfileDetailsResponse(
        Long id,
        String fullName,
        String email,
        String role,
        String avatarUrl,
        String headline,
        String phone,
        String location,
        CandidateProfileData.JobPreferences jobPreferences,
        List<String> skills,
        List<CandidateProfileData.Experience> experiences,
        List<CandidateProfileData.Education> education,
        LocalDateTime createdAt) {
}
