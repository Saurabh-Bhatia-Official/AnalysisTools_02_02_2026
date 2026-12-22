package com.careerportal.app.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.Set;

public record JobAlertRequest(
        @NotBlank @Size(max = 120) String name,
        @Size(max = 200) String keywords,
        @Size(max = 120) String jobTitle,
        @Size(max = 120) String location,
        @Size(max = 50) String jobType,
        @Size(max = 80) String experienceLevel,
        Set<@Size(max = 100) String> skills) { }
