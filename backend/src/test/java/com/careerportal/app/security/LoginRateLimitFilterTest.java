package com.careerportal.app.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;

class LoginRateLimitFilterTest {

    @Test
    void rateLimitsSensitiveAuthEndpointAndSetsRetryAfterHeader() throws Exception {
        LoginRateLimitFilter filter = new LoginRateLimitFilter(new ObjectMapper());
        for (int i = 0; i < 10; i++) {
            MockHttpServletRequest request = new MockHttpServletRequest("POST", "/api/auth/forgot-password");
            request.setServletPath("/api/auth/forgot-password");
            request.setRemoteAddr("198.51.100.5");
            MockHttpServletResponse response = new MockHttpServletResponse();
            filter.doFilter(request, response, new MockFilterChain());
            assertEquals(200, response.getStatus());
        }

        MockHttpServletRequest blocked = new MockHttpServletRequest("POST", "/api/auth/forgot-password");
        blocked.setServletPath("/api/auth/forgot-password");
        blocked.setRemoteAddr("198.51.100.5");
        MockHttpServletResponse blockedResponse = new MockHttpServletResponse();
        filter.doFilter(blocked, blockedResponse, new MockFilterChain());

        assertEquals(429, blockedResponse.getStatus());
        assertNotNull(blockedResponse.getHeader("Retry-After"));
    }

    @Test
    void separatesRateLimitBucketsByEndpoint() throws Exception {
        LoginRateLimitFilter filter = new LoginRateLimitFilter(new ObjectMapper());
        for (int i = 0; i < 11; i++) {
            MockHttpServletRequest request = new MockHttpServletRequest("POST", "/api/auth/resend-reset-otp");
            request.setServletPath("/api/auth/resend-reset-otp");
            request.setRemoteAddr("198.51.100.9");
            filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());
        }

        MockHttpServletRequest login = new MockHttpServletRequest("POST", "/api/auth/login");
        login.setServletPath("/api/auth/login");
        login.setRemoteAddr("198.51.100.9");
        MockHttpServletResponse loginResponse = new MockHttpServletResponse();
        filter.doFilter(login, loginResponse, new MockFilterChain());

        assertEquals(200, loginResponse.getStatus());
    }
}
