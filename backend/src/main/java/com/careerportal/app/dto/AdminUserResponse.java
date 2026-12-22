package com.careerportal.app.dto;

import com.careerportal.app.model.User;
import java.time.LocalDateTime;

public record AdminUserResponse(Long id, String name, String email, String role,
        String status, LocalDateTime createdAt) {
    public static AdminUserResponse from(User user) {
        return new AdminUserResponse(user.getId(), user.getName(), user.getEmail(),
                user.getRole().name(), user.getAccountStatus().name(), user.getCreatedAt());
    }
}
