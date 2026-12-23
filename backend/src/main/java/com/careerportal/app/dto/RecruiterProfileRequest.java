package com.careerportal.app.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RecruiterProfileRequest(
        @NotBlank @Size(max = 120) String fullName,
        @Size(max = 160) String companyName,
        @Size(max = 120) String title,
        @Size(max = 120) String department,
        @Size(max = 120) String location,
        @Size(max = 255) String website,
        @Size(max = 40) String phone,
        @Size(max = 1500) String bio) { }
