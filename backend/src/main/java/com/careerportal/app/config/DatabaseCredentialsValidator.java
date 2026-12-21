package com.careerportal.app.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class DatabaseCredentialsValidator {

    public DatabaseCredentialsValidator(
            @Value("${spring.datasource.username}") String username,
            @Value("${spring.datasource.password}") String password) {
        if (username.isBlank() || password.isBlank()) {
            throw new IllegalStateException(
                    "DB_USERNAME and DB_PASSWORD must be configured.");
        }
    }
}
