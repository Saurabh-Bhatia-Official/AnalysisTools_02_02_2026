package com.careerportal.app.config;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class DatabaseCredentialsValidatorTest {

    @Test
    void rejectsBlankDatabaseCredentialsWithoutEchoingValues() {
        String configuredUsername = "unprinted-user-marker";
        IllegalStateException exception = assertThrows(
                IllegalStateException.class,
                () -> new DatabaseCredentialsValidator(
                        configuredUsername, ""));

        assertTrue(exception.getMessage().contains("DB_USERNAME"));
        assertFalse(exception.getMessage().contains(configuredUsername));
    }
}
