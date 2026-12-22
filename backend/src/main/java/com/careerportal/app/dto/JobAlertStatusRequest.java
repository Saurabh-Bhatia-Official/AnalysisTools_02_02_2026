package com.careerportal.app.dto;

import jakarta.validation.constraints.NotNull;

public record JobAlertStatusRequest(@NotNull Boolean active) { }
