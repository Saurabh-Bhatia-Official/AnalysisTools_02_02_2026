package com.careerportal.app.security;

import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.cors.CorsConfiguration;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;

class SecurityConfigTest {

    @Test
    void productionCorsAllowsOnlyExplicitHttpsOriginsWithoutCredentials() {
        MockEnvironment environment = new MockEnvironment();
        environment.setActiveProfiles("prod");
        SecurityConfig config = new SecurityConfig(
                mock(UserRepository.class),
                mock(PasswordEncoder.class),
                environment,
                "https://portal.example.test,https://admin.example.test",
                new ObjectMapper());

        CorsConfiguration cors = config.corsConfigurationSource()
                .getCorsConfiguration(
                        new MockHttpServletRequest("GET", "/api/health"));

        assertEquals(
                List.of("https://portal.example.test", "https://admin.example.test"),
                cors.getAllowedOrigins());
        assertFalse(cors.getAllowCredentials());
    }

    @Test
    void productionCorsRejectsHttpAndWildcardOrigins() {
        MockEnvironment environment = new MockEnvironment();
        environment.setActiveProfiles("prod");

        SecurityConfig httpConfig = new SecurityConfig(
                mock(UserRepository.class),
                mock(PasswordEncoder.class),
                environment,
                "http://portal.example.test",
                new ObjectMapper());
        SecurityConfig wildcardConfig = new SecurityConfig(
                mock(UserRepository.class),
                mock(PasswordEncoder.class),
                environment,
                "https://*.example.test",
                new ObjectMapper());

        assertThrows(
                IllegalStateException.class,
                httpConfig::corsConfigurationSource);
        assertThrows(
                IllegalStateException.class,
                wildcardConfig::corsConfigurationSource);
    }
}
