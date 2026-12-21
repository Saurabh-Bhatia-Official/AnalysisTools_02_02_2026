package com.careerportal.app.dto;

import java.time.LocalDateTime;

public class CandidateProfileResponse {

    private Long id;
    private String name;
    private String email;
    private LocalDateTime createdAt;

    public CandidateProfileResponse(
            Long id,
            String name,
            String email,
            LocalDateTime createdAt) {
        this.id = id;
        this.name = name;
        this.email = email;
        this.createdAt = createdAt;
    }

    public Long getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public String getEmail() {
        return email;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }
}   