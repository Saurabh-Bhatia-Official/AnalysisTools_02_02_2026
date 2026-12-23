package com.careerportal.app.service;

import com.careerportal.app.model.LoginSession;
import com.careerportal.app.model.RefreshToken;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.LoginSessionRepository;
import com.careerportal.app.repository.RefreshTokenRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtService;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class LoginSessionService {
    private final LoginSessionRepository sessions;
    private final RefreshTokenRepository refreshTokens;
    private final UserRepository users;
    private final UserDetailsService userDetailsService;
    private final JwtService jwtService;
    private final Clock clock;
    private final long refreshLifetimeDays;
    private final SecureRandom random = new SecureRandom();

    public LoginSessionService(LoginSessionRepository sessions,
            RefreshTokenRepository refreshTokens, UserRepository users,
            UserDetailsService userDetailsService, JwtService jwtService, Clock clock,
            @Value("${app.auth.refresh-token-days:30}") long refreshLifetimeDays) {
        this.sessions = sessions;
        this.refreshTokens = refreshTokens;
        this.users = users;
        this.userDetailsService = userDetailsService;
        this.jwtService = jwtService;
        this.clock = clock;
        this.refreshLifetimeDays = Math.max(1, Math.min(90, refreshLifetimeDays));
    }

    @Transactional
    public Tokens start(User user) {
        LocalDateTime now = LocalDateTime.now(clock);
        LoginSession session = new LoginSession();
        session.setUser(user);
        session.setSessionId(UUID.randomUUID().toString());
        session.setExpiresAt(now.plusDays(refreshLifetimeDays));
        sessions.save(session);
        String refreshToken = newRefreshToken();
        saveRefreshToken(session, refreshToken, now.plusDays(refreshLifetimeDays));
        return new Tokens(jwtService.generateToken(userDetailsService.loadUserByUsername(
                user.getEmail()), user.getTokenVersion(), session.getSessionId()), refreshToken, true);
    }

    @Transactional
    public Tokens rotate(String rawToken) {
        if (rawToken == null || rawToken.isBlank() || rawToken.length() > 512) return Tokens.invalid();
        RefreshToken token = refreshTokens.findByTokenHash(hash(rawToken)).orElse(null);
        if (token == null) return Tokens.invalid();
        LocalDateTime now = LocalDateTime.now(clock);
        LoginSession session = token.getSession();
        if (token.getConsumedAt() != null) {
            session.revoke(now);
            sessions.save(session);
            return Tokens.invalid();
        }
        if (!token.getExpiresAt().isAfter(now) || !session.isActiveAt(now)
                || !session.getUser().isActive()) {
            session.revoke(now);
            sessions.save(session);
            return Tokens.invalid();
        }

        token.consume(now);
        refreshTokens.save(token);
        String rotated = newRefreshToken();
        LocalDateTime expiration = now.plusDays(refreshLifetimeDays);
        session.setExpiresAt(expiration);
        sessions.save(session);
        saveRefreshToken(session, rotated, expiration);
        User user = session.getUser();
        UserDetails details = userDetailsService.loadUserByUsername(user.getEmail());
        return new Tokens(jwtService.generateToken(details, user.getTokenVersion(),
                session.getSessionId()), rotated, true);
    }

    @Transactional(readOnly = true)
    public boolean isActive(String sessionId, Long userId) {
        return sessionId != null && sessions
                .findBySessionIdAndUserIdAndRevokedAtIsNullAndExpiresAtAfter(
                        sessionId, userId, LocalDateTime.now(clock))
                .filter(session -> session.getUser().isActive())
                .isPresent();
    }

    @Transactional
    public void logout(String accessToken, String email) {
        User user = users.findByEmailForUpdate(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentication required."));
        String sessionId = null;
        try { sessionId = jwtService.extractSessionId(accessToken); }
        catch (RuntimeException ignored) { /* A legacy token is invalidated below. */ }
        if (sessionId == null) {
            user.setTokenVersion(user.getTokenVersion() + 1);
            users.save(user);
            return;
        }
        sessions.findForUpdate(sessionId, user.getId())
                .ifPresent(session -> {
                    session.revoke(LocalDateTime.now(clock));
                    sessions.save(session);
                });
    }

    private void saveRefreshToken(LoginSession session, String raw, LocalDateTime expiration) {
        RefreshToken record = new RefreshToken();
        record.setSession(session);
        record.setTokenHash(hash(raw));
        record.setExpiresAt(expiration);
        refreshTokens.save(record);
    }

    private String newRefreshToken() {
        byte[] bytes = new byte[48];
        random.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private String hash(String raw) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256")
                    .digest(raw.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable.", exception);
        }
    }

    public record Tokens(String accessToken, String refreshToken, boolean valid) {
        static Tokens invalid() { return new Tokens(null, null, false); }
    }
}
