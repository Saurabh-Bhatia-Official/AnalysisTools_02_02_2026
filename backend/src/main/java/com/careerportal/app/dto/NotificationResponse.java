package com.careerportal.app.dto;

import com.careerportal.app.model.Notification;
import java.time.LocalDateTime;

public record NotificationResponse(
        Long id, String title, String message, String type,
        String relatedEntityType, Long relatedEntityId,
        boolean read, LocalDateTime createdAt, LocalDateTime readAt) {
    public static NotificationResponse from(Notification notification) {
        return new NotificationResponse(notification.getId(), notification.getTitle(),
                notification.getMessage(), notification.getType().name(),
                notification.getRelatedEntityType(), notification.getRelatedEntityId(),
                notification.isRead(), notification.getCreatedAt(), notification.getReadAt());
    }
}
