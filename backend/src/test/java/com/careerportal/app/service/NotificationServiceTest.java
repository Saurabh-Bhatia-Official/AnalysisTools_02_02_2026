package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.ApplicationStatusHistory;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Notification;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.NotificationRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.test.util.ReflectionTestUtils;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class NotificationServiceTest {
    @Mock NotificationRepository notifications;
    @Mock UserRepository users;
    NotificationService service;
    User candidate;

    @BeforeEach void setUp() {
        service = new NotificationService(notifications, users);
        candidate = new User(); candidate.setId(12L); candidate.setEmail("candidate@example.com");
        candidate.setRole(Role.CANDIDATE);
    }

    @Test void listsAndCountsOnlyCurrentUsersRows() {
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        Notification item = new Notification(); item.setRecipient(candidate); item.setTitle("Status");
        item.setMessage("Updated"); item.setType(com.careerportal.app.model.NotificationType.APPLICATION_STATUS);
        item.setRelatedEntityType("APPLICATION"); item.setRelatedEntityId(5L);
        when(notifications.findByRecipientIdOrderByCreatedAtDescIdDesc(eq(12L), any(PageRequest.class)))
                .thenReturn(new PageImpl<>(java.util.List.of(item)));
        when(notifications.countByRecipientIdAndReadStatusFalse(12L)).thenReturn(1L);
        assertEquals(1, service.list(candidate.getEmail(), 0, 20).items().size());
        assertEquals(1, service.unreadCount(candidate.getEmail()));
        verify(notifications).findByRecipientIdOrderByCreatedAtDescIdDesc(eq(12L), any(PageRequest.class));
    }

    @Test void cannotMarkAnotherUsersNotificationRead() {
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        when(notifications.findOwnedForUpdate(9L, 12L)).thenReturn(Optional.empty());
        assertThrows(ResponseStatusException.class, () -> service.markRead(9L, candidate.getEmail()));
    }

    @Test void recipientCanMarkNotificationsReadAndDeleteOwnRows() {
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        Notification notification = new Notification();
        notification.setRecipient(candidate); notification.setTitle("Status");
        notification.setMessage("Updated");
        notification.setType(com.careerportal.app.model.NotificationType.APPLICATION_STATUS);
        notification.setRelatedEntityType("APPLICATION");
        when(notifications.findOwnedForUpdate(9L, 12L)).thenReturn(Optional.of(notification));
        when(notifications.markAllRead(eq(12L), any())).thenReturn(2);
        when(notifications.deleteByIdAndRecipientId(9L, 12L)).thenReturn(1);
        when(notifications.deleteByRecipientId(12L)).thenReturn(3L);

        assertTrue(service.markRead(9L, candidate.getEmail()).read());
        assertEquals(2, service.markAllRead(candidate.getEmail()));
        service.delete(9L, candidate.getEmail());
        assertEquals(3, service.clear(candidate.getEmail()));
        verify(notifications).deleteByIdAndRecipientId(9L, 12L);
        verify(notifications).deleteByRecipientId(12L);
    }

    @Test void statusEventIsIdempotentAndContainsApplicationDeepLink() {
        Application app = new Application(); ReflectionTestUtils.setField(app, "id", 44L); app.setCandidate(candidate);
        Job job = new Job(); job.setTitle("Backend Engineer"); app.setJob(job);
        ApplicationStatusHistory history = new ApplicationStatusHistory(); ReflectionTestUtils.setField(history, "id", 77L);
        history.setNewStatus(ApplicationStatus.UNDER_REVIEW);
        when(notifications.existsByDeduplicationKey("application-status:77")).thenReturn(false, true);
        service.applicationStatusChanged(app, history);
        service.applicationStatusChanged(app, history);
        ArgumentCaptor<Notification> saved = ArgumentCaptor.forClass(Notification.class);
        verify(notifications, times(1)).save(saved.capture());
        assertEquals(candidate, saved.getValue().getRecipient());
        assertEquals("APPLICATION", saved.getValue().getRelatedEntityType());
        assertEquals(44L, saved.getValue().getRelatedEntityId());
        assertEquals("application-status:77", saved.getValue().getDeduplicationKey());
    }

    @Test void jobEventIsDeduplicatedByCandidateAndJob() {
        Job job = new Job(); job.setId(91L); job.setTitle("Data Engineer"); job.setCompanyName("Acme");
        when(notifications.existsByDeduplicationKey("job-alert:12:91")).thenReturn(false, true);
        service.jobMatched(candidate, job); service.jobMatched(candidate, job);
        verify(notifications, times(1)).save(any(Notification.class));
    }
}
