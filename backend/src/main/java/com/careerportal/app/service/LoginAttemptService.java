package com.careerportal.app.service;

import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import java.time.Clock;
import java.time.LocalDateTime;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.web.server.ResponseStatusException;

@Service
public class LoginAttemptService {
    private final UserRepository users;
    private final Clock clock;
    private final int maximumAttempts;
    private final long lockMinutes;

    public LoginAttemptService(UserRepository users, Clock clock,
            @Value("${app.auth.login.max-failed-attempts:5}") int maximumAttempts,
            @Value("${app.auth.login.lock-minutes:15}") long lockMinutes) {
        this.users = users;
        this.clock = clock;
        this.maximumAttempts = Math.max(3, Math.min(20, maximumAttempts));
        this.lockMinutes = Math.max(1, Math.min(120, lockMinutes));
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void ensureAllowed(String email) {
        users.findByEmailForUpdate(email).ifPresent(user -> {
            LocalDateTime now = LocalDateTime.now(clock);
            if (user.isLoginLocked(now)) {
                throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
                        "Too many failed sign-in attempts. Try again after the temporary lockout.");
            }
            if (user.getLockedUntil() != null) {
                user.setLockedUntil(null);
                user.setFailedLoginAttempts(0);
                users.save(user);
            }
        });
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void failed(String email) {
        users.findByEmailForUpdate(email).ifPresent(user -> {
            LocalDateTime now = LocalDateTime.now(clock);
            if (user.isLoginLocked(now)) return;
            int attempts = user.getFailedLoginAttempts() + 1;
            user.setFailedLoginAttempts(attempts);
            if (attempts >= maximumAttempts) {
                user.setLockedUntil(now.plusMinutes(lockMinutes));
                user.setFailedLoginAttempts(0);
            }
            users.save(user);
        });
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void succeeded(String email) {
        users.findByEmailForUpdate(email).ifPresent(user -> {
            user.setFailedLoginAttempts(0);
            user.setLockedUntil(null);
            users.save(user);
        });
    }
}
