package com.careerportal.app.security;

import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.Test;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetails;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class JwtServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String TEST_SECRET = Base64.getEncoder().encodeToString(
            "career-portal-test-key-32-bytes!!".getBytes(StandardCharsets.UTF_8));

    private final JwtService jwtService = new JwtService(TEST_SECRET);
    private final UserDetails candidate = User.withUsername(EMAIL)
            .password("encoded-password")
            .roles("CANDIDATE")
            .build();

    @Test
    void generatedTokenUsesEmailSubjectAndValidatesForItsUser() {
        String token = jwtService.generateToken(candidate);

        assertEquals(EMAIL, jwtService.extractUsername(token));
        assertTrue(jwtService.isTokenValid(token, candidate));
    }

    @Test
    void tokenVersionAllowsCurrentTokensAndRejectsTokensIssuedBeforePasswordReset() {
        String token = jwtService.generateToken(candidate, 3);

        assertTrue(jwtService.isTokenValid(token, candidate, 3));
        assertFalse(jwtService.isTokenValid(token, candidate, 4));
    }

    @Test
    void rejectsExpiredTokenAndDifferentAuthenticatedPrincipal() {
        Instant now = Instant.now();
        String expiredToken = Jwts.builder()
                .subject(EMAIL)
                .issuedAt(Date.from(now.minusSeconds(60)))
                .expiration(Date.from(now.minusSeconds(1)))
                .signWith(Keys.hmacShaKeyFor(Decoders.BASE64.decode(TEST_SECRET)))
                .compact();

        UserDetails otherUser = User.withUsername("other@example.com")
                .password("encoded-password")
                .roles("CANDIDATE")
                .build();

        assertFalse(jwtService.isTokenValid(expiredToken, candidate));
        assertFalse(jwtService.isTokenValid(
                jwtService.generateToken(candidate), otherUser));
    }

    @Test
    void rejectsMalformedTokenWithoutExposingTokenContents() {
        assertFalse(jwtService.isTokenValid("not-a-jwt", candidate));
    }

    @Test
    void rejectsInvalidSigningKeyConfigurationWithoutEchoingTheValue() {
        String invalidSecret = Base64.getEncoder().encodeToString(
                "short".getBytes(StandardCharsets.UTF_8));

        IllegalStateException exception = assertThrows(
                IllegalStateException.class,
                () -> new JwtService(invalidSecret));

        assertTrue(exception.getMessage().contains("JWT_SECRET"));
        assertFalse(exception.getMessage().contains(invalidSecret));
    }
}
