
package com.careerportal.app.security;

import java.util.Date;
import java.util.UUID;

import javax.crypto.SecretKey;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.stereotype.Service;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;

@Service
public class JwtService {

    private static final Logger logger = LoggerFactory.getLogger(JwtService.class);

    private final SecretKey signingKey;

    public JwtService(@Value("${jwt.secret}") String secret) {
        try {
            this.signingKey = Keys.hmacShaKeyFor(Decoders.BASE64.decode(secret));
        } catch (RuntimeException exception) {
            throw new IllegalStateException(
                    "JWT_SECRET must be valid Base64 encoding of a key containing at least 256 bits");
        }
    }

    public String generateToken(UserDetails userDetails) {
        return generateToken(userDetails, 0);
    }

    public String generateToken(UserDetails userDetails, int tokenVersion) {
        return generateToken(userDetails, tokenVersion, null);
    }

    public String generateToken(UserDetails userDetails, int tokenVersion, String sessionId) {

        long currentTime = System.currentTimeMillis();

        return Jwts.builder()
                .subject(userDetails.getUsername())
                .claim("tokenVersion", tokenVersion)
                .claim("sid", sessionId)
                .id(UUID.randomUUID().toString())
                .issuedAt(new Date(currentTime))
                .expiration(new Date(currentTime + 1000L * 60 * 60 * 24))
                .signWith(signingKey)
                .compact();
    }

    public String extractUsername(String token) {
        return extractAllClaims(token).getSubject();
    }

    public String extractSessionId(String token) {
        Object value = extractAllClaims(token).get("sid");
        return value instanceof String sessionId && !sessionId.isBlank() ? sessionId : null;
    }

    public boolean isTokenValid(String token, UserDetails userDetails) {
        return isTokenValid(token, userDetails, 0);
    }

    public boolean isTokenValid(
            String token, UserDetails userDetails, int currentTokenVersion) {
        try {
            Claims claims = extractAllClaims(token);
            String username = claims.getSubject();

            if (!username.equals(userDetails.getUsername())) {
                logger.warn("JWT rejected: subject does not match the loaded user");
                return false;
            }

            Object versionClaim = claims.get("tokenVersion");
            int tokenVersion = versionClaim instanceof Number number
                    ? number.intValue()
                    : 0;
            if (tokenVersion != currentTokenVersion) {
                logger.warn("JWT rejected: account token version has changed");
                return false;
            }

            if (claims.getExpiration() == null
                    || !claims.getExpiration().after(new Date())) {
                logger.warn("JWT rejected: token has expired");
                return false;
            }

            return true;

        } catch (RuntimeException exception) {
            logger.warn(
                    "JWT claim or signature validation failed ({})",
                    exception.getClass().getSimpleName());
            return false;
        }
    }

    private Claims extractAllClaims(String token) {
        return Jwts.parser()
                .verifyWith(signingKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }
}
