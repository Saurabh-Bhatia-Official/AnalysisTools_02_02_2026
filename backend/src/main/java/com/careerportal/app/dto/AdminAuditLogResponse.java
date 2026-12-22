package com.careerportal.app.dto;

import com.careerportal.app.model.AdminAuditLog;
import java.time.LocalDateTime;

public record AdminAuditLogResponse(Long id, Long actorId, String actorName,
        String action, String targetType, Long targetId, String previousValue,
        String newValue, String details, LocalDateTime createdAt) {
    public static AdminAuditLogResponse from(AdminAuditLog log) {
        return new AdminAuditLogResponse(log.getId(), log.getActor().getId(),
                log.getActor().getName(), log.getAction(), log.getTargetType(),
                log.getTargetId(), log.getPreviousValue(), log.getNewValue(),
                log.getDetails(), log.getCreatedAt());
    }
}
