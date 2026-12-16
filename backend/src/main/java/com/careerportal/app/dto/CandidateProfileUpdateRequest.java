package com.careerportal.app.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

@JsonIgnoreProperties(ignoreUnknown = true)
public record CandidateProfileUpdateRequest(
        @NotBlank @Size(max = 120) String fullName,
        @Size(max = 500) String avatarUrl,
        @Size(max = 200) String headline,
        @Size(max = 40) String phone,
        @Size(max = 200) String location,
        @Valid CandidateProfileData.JobPreferences jobPreferences,
        @Size(max = 100) List<@Size(max = 100) String> skills,
        @Size(max = 50) List<CandidateProfileData.Experience> experiences,
        @Size(max = 50) List<CandidateProfileData.Education> education) {

    public CandidateProfileData toProfileData() {
        return new CandidateProfileData(
                avatarUrl,
                headline,
                phone,
                location,
                jobPreferences,
                skills,
                experiences,
                education);
    }
}
