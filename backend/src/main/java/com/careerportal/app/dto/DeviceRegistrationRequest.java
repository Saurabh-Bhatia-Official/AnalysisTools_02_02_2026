package com.careerportal.app.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record DeviceRegistrationRequest(
        @NotBlank @Size(max = 4096) String token,
        @NotBlank @Pattern(regexp = "ANDROID|IOS|WEB") String platform) { }
