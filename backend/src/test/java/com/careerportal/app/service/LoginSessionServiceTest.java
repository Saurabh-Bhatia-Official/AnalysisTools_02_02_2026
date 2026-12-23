package com.careerportal.app.service;

import com.careerportal.app.model.LoginSession;
import com.careerportal.app.model.RefreshToken;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.LoginSessionRepository;
import com.careerportal.app.repository.RefreshTokenRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtService;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class LoginSessionServiceTest {
    @Test
    void hashesRefreshTokenRotatesItAndRevokesSessionOnReuse() {
        LoginSessionRepository sessions = mock(LoginSessionRepository.class);
        RefreshTokenRepository refreshTokens = mock(RefreshTokenRepository.class);
        UserRepository users = mock(UserRepository.class);
        UserDetailsService detailsService = mock(UserDetailsService.class);
        JwtService jwtService = mock(JwtService.class);
        User user = new User();
        user.setId(11L);
        user.setEmail("candidate@example.com");
        user.setRole(Role.CANDIDATE);
        UserDetails details = org.springframework.security.core.userdetails.User
                .withUsername(user.getEmail()).password("hash").roles("CANDIDATE").build();
        when(detailsService.loadUserByUsername(user.getEmail())).thenReturn(details);
        when(jwtService.generateToken(eq(details), eq(0), anyString())).thenReturn("access-token");
        when(sessions.save(any(LoginSession.class))).thenAnswer(call -> call.getArgument(0));
        when(refreshTokens.save(any(RefreshToken.class))).thenAnswer(call -> call.getArgument(0));
        LoginSessionService service = new LoginSessionService(sessions, refreshTokens, users,
                detailsService, jwtService,
                Clock.fixed(Instant.parse("2026-12-23T00:00:00Z"), ZoneOffset.UTC), 30);

        LoginSessionService.Tokens initial = service.start(user);
        org.mockito.ArgumentCaptor<RefreshToken> stored =
                org.mockito.ArgumentCaptor.forClass(RefreshToken.class);
        org.mockito.Mockito.verify(refreshTokens).save(stored.capture());
        RefreshToken record = stored.getValue();
        assertNotEquals(initial.refreshToken(), record.getTokenHash());
        assertTrue(record.getTokenHash().matches("[0-9a-f]{64}"));
        when(refreshTokens.findByTokenHash(record.getTokenHash())).thenReturn(Optional.of(record));

        LoginSessionService.Tokens rotated = service.rotate(initial.refreshToken());
        assertTrue(rotated.valid());
        assertNotEquals(initial.refreshToken(), rotated.refreshToken());
        assertNotNull(record.getConsumedAt());

        LoginSessionService.Tokens replay = service.rotate(initial.refreshToken());
        assertFalse(replay.valid());
        assertNotNull(record.getSession().getRevokedAt());
    }
}
