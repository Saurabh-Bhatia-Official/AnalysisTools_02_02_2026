package com.careerportal.app.dto;

import com.careerportal.app.model.JobModerationStatus;
import jakarta.validation.constraints.NotNull;

public record JobModerationRequest(@NotNull JobModerationStatus status) { }
