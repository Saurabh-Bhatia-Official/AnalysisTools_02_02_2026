package com.careerportal.app.security;

import com.careerportal.app.dto.ApiErrorResponse;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

@Component
public class LoginRateLimitFilter extends OncePerRequestFilter {
    private static final long WINDOW_MILLIS = 5 * 60 * 1000L;
    private static final int MAX_TRACKED_KEYS = 10_000;
    private static final Map<String, Integer> ENDPOINT_LIMITS = Map.of(
            "/api/auth/login", 30,
            "/api/auth/register", 15,
            "/api/auth/refresh", 60,
            "/api/auth/verify-email", 20,
            "/api/auth/resend-verification-otp", 10,
            "/api/auth/forgot-password", 10,
            "/api/auth/verify-reset-otp", 20,
            "/api/auth/resend-reset-otp", 10,
            "/api/auth/reset-password", 15
    );

    private final ConcurrentHashMap<String, Window> requests = new ConcurrentHashMap<>();
    private final ObjectMapper mapper;

    public LoginRateLimitFilter(ObjectMapper mapper) {
        this.mapper = mapper;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !"POST".equalsIgnoreCase(request.getMethod())
                || !ENDPOINT_LIMITS.containsKey(request.getServletPath());
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
            FilterChain chain) throws ServletException, IOException {
        long now = System.currentTimeMillis();
        String path = request.getServletPath();
        int maxRequests = ENDPOINT_LIMITS.getOrDefault(path, 30);
        String key = resolveClientIp(request) + ":" + path;
        Window window = requests.compute(key, (ignored, current) ->
                current == null || now - current.startedAt >= WINDOW_MILLIS
                        ? new Window(now, 1) : new Window(current.startedAt, current.count + 1));
        if (requests.size() > MAX_TRACKED_KEYS) {
            requests.entrySet().removeIf(entry -> now - entry.getValue().startedAt >= WINDOW_MILLIS);
        }
        if (window.count > maxRequests) {
            long retryAfterSeconds = Math.max(1L,
                    (window.startedAt + WINDOW_MILLIS - now + 999L) / 1000L);
            response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(retryAfterSeconds));
            response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            mapper.writeValue(response.getOutputStream(), new ApiErrorResponse(429,
                    "Too Many Requests",
                    "Too many requests. Please wait " + retryAfterSeconds + " seconds and try again."));
            return;
        }
        chain.doFilter(request, response);
    }

    private String resolveClientIp(HttpServletRequest request) {
        String addr = request.getRemoteAddr();
        return addr == null || addr.isBlank() ? "unknown" : addr;
    }

    private record Window(long startedAt, int count) { }
}
