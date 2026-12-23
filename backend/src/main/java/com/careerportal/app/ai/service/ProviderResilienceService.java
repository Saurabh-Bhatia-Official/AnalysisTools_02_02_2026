package com.careerportal.app.ai.service;

import java.util.Locale;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ProviderResilienceService {
    private static final int MAX_ATTEMPTS = 2;
    private static final int FAILURE_THRESHOLD = 5;
    private static final long OPEN_MILLIS = 30_000;
    private final ConcurrentHashMap<String, Circuit> circuits = new ConcurrentHashMap<>();

    public <T> T execute(String provider, Supplier<T> request) {
        Circuit circuit = circuits.computeIfAbsent(provider, ignored -> new Circuit());
        synchronized (circuit) {
            if (circuit.openUntil > System.currentTimeMillis()) {
                throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                        "The selected AI provider is temporarily unavailable.");
            }
            if (circuit.openUntil != 0) circuit.openUntil = 0;
        }
        for (int attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
            try {
                T result = request.get();
                synchronized (circuit) { circuit.failures = 0; circuit.openUntil = 0; }
                return result;
            } catch (ResponseStatusException exception) {
                if (!retryable(exception) || attempt == MAX_ATTEMPTS) {
                    if (retryable(exception)) fail(circuit);
                    throw exception;
                }
                try { Thread.sleep(100L * attempt); }
                catch (InterruptedException interrupted) {
                    Thread.currentThread().interrupt();
                    throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                            "AI provider request was interrupted.");
                }
            } catch (RuntimeException exception) {
                if (attempt == MAX_ATTEMPTS) {
                    fail(circuit);
                    throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
                            "AI provider request failed.");
                }
                try { Thread.sleep(100L * attempt); }
                catch (InterruptedException interrupted) {
                    Thread.currentThread().interrupt();
                    throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                            "AI provider request was interrupted.");
                }
            }
        }
        throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "AI provider request failed.");
    }

    private boolean retryable(ResponseStatusException exception) {
        if (exception.getStatusCode().value() == 503 || exception.getStatusCode().value() == 504) return true;
        String reason = exception.getReason();
        if (reason == null) return false;
        String lower = reason.toLowerCase(Locale.ROOT);
        if (lower.contains("http 401") || lower.contains("http 403") || lower.contains("http 400")) return false;
        return exception.getStatusCode().is5xxServerError()
                || lower.contains("http 429") || lower.contains("http 500")
                || lower.contains("http 502") || lower.contains("http 503");
    }

    private void fail(Circuit circuit) {
        synchronized (circuit) {
            circuit.failures++;
            if (circuit.failures >= FAILURE_THRESHOLD) circuit.openUntil = System.currentTimeMillis() + OPEN_MILLIS;
        }
    }

    private static final class Circuit { private int failures; private long openUntil; }
}
