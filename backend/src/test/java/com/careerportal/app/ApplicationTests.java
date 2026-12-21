package com.careerportal.app;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import java.security.SecureRandom;
import java.util.Base64;

@SpringBootTest
class ApplicationTests {

    private static final String TEST_JWT_SECRET = testSecret();
    private static final String TEST_ENCRYPTION_SECRET = testSecret();

    @DynamicPropertySource
    static void testConfiguration(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url",
                () -> "jdbc:h2:mem:careerportal;DB_CLOSE_DELAY=-1");
        registry.add("spring.datasource.driver-class-name",
                () -> "org.h2.Driver");
        registry.add("spring.datasource.username", () -> "sa");
        registry.add("spring.datasource.password", () -> "test-only");
        registry.add("jwt.secret", () -> TEST_JWT_SECRET);
        registry.add("app.encryption.secret", () -> TEST_ENCRYPTION_SECRET);
    }

    @Test
    void contextLoads() {
    }

    private static String testSecret() {
        byte[] key = new byte[32];
        new SecureRandom().nextBytes(key);
        return Base64.getEncoder().encodeToString(key);
    }
}
