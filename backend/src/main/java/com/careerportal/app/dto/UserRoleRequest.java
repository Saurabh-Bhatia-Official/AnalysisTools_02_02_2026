package com.careerportal.app.dto;

import com.careerportal.app.model.Role;
import jakarta.validation.constraints.NotNull;

public record UserRoleRequest(@NotNull Role role) { }
