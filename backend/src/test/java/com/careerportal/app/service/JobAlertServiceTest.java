package com.careerportal.app.service;

import com.careerportal.app.dto.JobAlertRequest;
import com.careerportal.app.model.JobAlert;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobAlertRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.Optional;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class JobAlertServiceTest {
    @Mock JobAlertRepository alerts;
    @Mock UserRepository users;

    @Test void rejectsAdminAndPreventsAlertOwnershipDisclosure() {
        JobAlertService service = new JobAlertService(alerts, users);
        User admin = new User(); admin.setId(1L); admin.setRole(Role.ADMIN);
        when(users.findByEmail("admin@example.com")).thenReturn(Optional.of(admin));
        assertThrows(ResponseStatusException.class, () -> service.list("admin@example.com"));

        User candidate = new User(); candidate.setId(2L); candidate.setRole(Role.CANDIDATE);
        when(users.findByEmail("candidate@example.com")).thenReturn(Optional.of(candidate));
        when(alerts.findOwnedForUpdate(4L, 2L)).thenReturn(Optional.empty());
        assertThrows(ResponseStatusException.class, () -> service.delete(4L, "candidate@example.com"));
    }

    @Test void requiresAtLeastOneMatchingPreference() {
        JobAlertService service = new JobAlertService(alerts, users);
        User candidate = new User(); candidate.setId(2L); candidate.setRole(Role.CANDIDATE);
        when(users.findByEmail("candidate@example.com")).thenReturn(Optional.of(candidate));
        assertThrows(ResponseStatusException.class, () -> service.create("candidate@example.com",
                new JobAlertRequest("Empty", null, null, null, null, null, Set.of())));
        verify(alerts, never()).save(any());
    }

    @Test void reactivationStartsMatchingFromTheCurrentTime() {
        JobAlertService service = new JobAlertService(alerts, users);
        User candidate = new User(); candidate.setId(2L); candidate.setRole(Role.CANDIDATE);
        JobAlert alert = new JobAlert(); alert.setActive(false);
        when(users.findByEmail("candidate@example.com")).thenReturn(Optional.of(candidate));
        when(alerts.findOwnedForUpdate(7L, 2L)).thenReturn(Optional.of(alert));
        var before = java.time.LocalDateTime.now();

        var response = service.setActive(7L, "candidate@example.com", true);

        assertTrue(response.active());
        assertFalse(alert.getLastProcessedAt().isBefore(before));
    }
}
