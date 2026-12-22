package com.careerportal.app.dto;

import com.careerportal.app.model.AccountStatus;
import jakarta.validation.constraints.NotNull;

public record AccountStatusRequest(@NotNull AccountStatus status) { }
