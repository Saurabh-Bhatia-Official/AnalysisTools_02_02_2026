package com.careerportal.app.ai.service;

import java.util.concurrent.atomic.AtomicInteger;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class ProviderResilienceServiceTest {
    @Test
    void retriesTemporaryFailuresButDoesNotRetryAuthenticationFailures() {
        ProviderResilienceService resilience = new ProviderResilienceService();
        AtomicInteger attempts = new AtomicInteger();

        String result = resilience.execute("test-retry", () -> {
            if (attempts.incrementAndGet() == 1) {
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "provider HTTP 502");
            }
            return "ok";
        });

        assertEquals("ok", result);
        assertEquals(2, attempts.get());
        AtomicInteger authAttempts = new AtomicInteger();
        ResponseStatusException authError = assertThrows(ResponseStatusException.class,
                () -> resilience.execute("test-auth", () -> {
                    authAttempts.incrementAndGet();
                    throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "provider HTTP 401");
                }));
        assertEquals(HttpStatus.BAD_GATEWAY, authError.getStatusCode());
        assertEquals(1, authAttempts.get());
    }
}
