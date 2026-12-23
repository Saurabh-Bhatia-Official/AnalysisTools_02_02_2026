package com.careerportal.app.dto;

import com.careerportal.app.model.JobStatus;
import jakarta.validation.constraints.NotNull;

public record JobLifecycleRequest(@NotNull JobStatus status) { }
