package com.careerportal.app.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "notification_deliveries", uniqueConstraints = @UniqueConstraint(
        name = "uk_notification_delivery_channel", columnNames = {"notification_id", "channel"}),
        indexes = @Index(name = "idx_notification_delivery_due", columnList = "status, next_attempt_at"))
public class NotificationDelivery {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "notification_id", nullable = false)
    private Notification notification;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "recipient_id", nullable = false)
    private User recipient;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 12)
    private NotificationDeliveryChannel channel;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 12)
    private NotificationDeliveryStatus status = NotificationDeliveryStatus.PENDING;
    @Column(name = "attempt_count", nullable = false)
    private int attemptCount;
    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;
    @Column(name = "next_attempt_at", nullable = false)
    private LocalDateTime nextAttemptAt;
    @Column(name = "delivered_at")
    private LocalDateTime deliveredAt;
    @Column(name = "last_error", length = 300)
    private String lastError;

    @PrePersist void onCreate() {
        if (createdAt == null) createdAt = LocalDateTime.now();
        if (nextAttemptAt == null) nextAttemptAt = createdAt;
    }
    public Long getId() { return id; }
    public Notification getNotification() { return notification; }
    public void setNotification(Notification notification) { this.notification = notification; }
    public User getRecipient() { return recipient; }
    public void setRecipient(User recipient) { this.recipient = recipient; }
    public NotificationDeliveryChannel getChannel() { return channel; }
    public void setChannel(NotificationDeliveryChannel channel) { this.channel = channel; }
    public NotificationDeliveryStatus getStatus() { return status; }
    public void setStatus(NotificationDeliveryStatus status) { this.status = status; }
    public int getAttemptCount() { return attemptCount; }
    public int incrementAttempts() { return ++attemptCount; }
    public LocalDateTime getNextAttemptAt() { return nextAttemptAt; }
    public void setNextAttemptAt(LocalDateTime nextAttemptAt) { this.nextAttemptAt = nextAttemptAt; }
    public void markDelivered(LocalDateTime at) { status = NotificationDeliveryStatus.DELIVERED; deliveredAt = at; lastError = null; }
    public void setLastError(String lastError) { this.lastError = lastError; }
}
