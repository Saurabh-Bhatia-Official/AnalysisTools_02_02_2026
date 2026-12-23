package com.careerportal.app.dto;

import java.time.LocalDateTime;

public record DashboardActivityResponse(String type, Long entityId, String title,
        String detail, LocalDateTime occurredAt, Double score) { }
