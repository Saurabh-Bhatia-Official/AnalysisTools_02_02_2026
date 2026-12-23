package com.careerportal.app.service;

import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class LoginAttemptServiceTest {
    @Test
    void temporaryLockoutStartsAtTheConfiguredFailureLimit() {
        UserRepository users = mock(UserRepository.class);
        User user = new User();
        user.setEmail("candidate@example.com");
        when(users.findByEmailForUpdate(user.getEmail())).thenReturn(Optional.of(user));
        Clock clock = Clock.fixed(Instant.parse("2026-12-23T00:00:00Z"), ZoneOffset.UTC);
        LoginAttemptService attempts = new LoginAttemptService(users, clock, 3, 15);

        attempts.failed(user.getEmail());
        attempts.failed(user.getEmail());
        attempts.failed(user.getEmail());

        assertEquals(LocalDateTime.of(2026, 12, 23, 0, 15), user.getLockedUntil());
        ResponseStatusException error = assertThrows(ResponseStatusException.class,
                () -> attempts.ensureAllowed(user.getEmail()));
        assertEquals(HttpStatus.TOO_MANY_REQUESTS, error.getStatusCode());
    }
}
