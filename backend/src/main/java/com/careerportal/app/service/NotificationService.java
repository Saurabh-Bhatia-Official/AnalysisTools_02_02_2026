package com.careerportal.app.service;

import com.careerportal.app.dto.NotificationPageResponse;
import com.careerportal.app.dto.NotificationResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatusHistory;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Notification;
import com.careerportal.app.model.NotificationType;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.NotificationRepository;
import com.careerportal.app.repository.UserRepository;
import java.time.LocalDateTime;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.beans.factory.annotation.Autowired;

@Service
public class NotificationService {
    private final NotificationRepository notifications;
    private final UserRepository users;
    private final NotificationDispatchService dispatchService;

    @Autowired
    public NotificationService(NotificationRepository notifications, UserRepository users,
            NotificationDispatchService dispatchService) {
        this.notifications = notifications;
        this.users = users;
        this.dispatchService = dispatchService;
    }

    public NotificationService(NotificationRepository notifications, UserRepository users) {
        this.notifications = notifications;
        this.users = users;
        this.dispatchService = null;
    }

    @Transactional(readOnly = true)
    public NotificationPageResponse list(String email, int page, int size) {
        User user = user(email);
        int safePage = Math.max(0, page);
        int safeSize = Math.max(1, Math.min(100, size));
        Page<Notification> result = notifications.findByRecipientIdOrderByCreatedAtDescIdDesc(
                user.getId(), PageRequest.of(safePage, safeSize));
        return new NotificationPageResponse(result.getContent().stream()
                .map(NotificationResponse::from).toList(), result.getNumber(), result.getSize(),
                result.getTotalElements(), result.getTotalPages(), result.hasNext());
    }

    @Transactional(readOnly = true)
    public long unreadCount(String email) {
        return notifications.countByRecipientIdAndReadStatusFalse(user(email).getId());
    }

    @Transactional
    public NotificationResponse markRead(Long id, String email) {
        User user = user(email);
        Notification notification = notifications.findOwnedForUpdate(id, user.getId())
                .orElseThrow(() -> notFound());
        notification.markRead(LocalDateTime.now());
        return NotificationResponse.from(notification);
    }

    @Transactional
    public int markAllRead(String email) {
        return notifications.markAllRead(user(email).getId(), LocalDateTime.now());
    }

    @Transactional
    public void delete(Long id, String email) {
        if (notifications.deleteByIdAndRecipientId(id, user(email).getId()) == 0) throw notFound();
    }

    @Transactional
    public long clear(String email) {
        return notifications.deleteByRecipientId(user(email).getId());
    }

    @Transactional
    public void applicationStatusChanged(Application application, ApplicationStatusHistory history) {
        String key = "application-status:" + history.getId();
        if (notifications.existsByDeduplicationKey(key)) return;
        Notification notification = base(application.getCandidate(), NotificationType.APPLICATION_STATUS,
                "Application status updated", "Your application for " + application.getJob().getTitle()
                        + " changed to " + history.getNewStatus().name() + ".",
                "APPLICATION", application.getId(), key);
        Notification saved = notifications.save(notification);
        if (dispatchService != null) dispatchService.queue(saved);
    }

    @Transactional
    public void jobMatched(User candidate, Job job) {
        String key = "job-alert:" + candidate.getId() + ":" + job.getId();
        if (notifications.existsByDeduplicationKey(key)) return;
        Notification saved = notifications.save(base(candidate, NotificationType.JOB_ALERT, "New job matches your alert",
                job.getTitle() + " at " + job.getCompanyName() + " matches your saved job alert.",
                "JOB", job.getId(), key));
        if (dispatchService != null) dispatchService.queue(saved);
    }

    private Notification base(User user, NotificationType type, String title, String message,
            String relatedType, Long relatedId, String key) {
        Notification notification = new Notification();
        notification.setRecipient(user);
        notification.setType(type);
        notification.setTitle(title);
        notification.setMessage(message);
        notification.setRelatedEntityType(relatedType);
        notification.setRelatedEntityId(relatedId);
        notification.setDeduplicationKey(key);
        return notification;
    }

    private User user(String email) {
        return users.findByEmail(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found."));
    }

    private ResponseStatusException notFound() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, "Notification not found.");
    }
}
