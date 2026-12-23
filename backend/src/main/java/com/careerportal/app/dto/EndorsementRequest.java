package com.careerportal.app.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

public record EndorsementRequest(
        @NotNull @Positive Long candidateId,
        @NotBlank @Size(max = 80) String skill,
        @Size(max = 80) String relationship,
        @NotBlank @Size(max = 1000) String comment) { }
