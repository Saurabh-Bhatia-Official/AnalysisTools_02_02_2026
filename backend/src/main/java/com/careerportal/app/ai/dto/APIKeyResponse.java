
package com.careerportal.app.ai.dto;

import com.careerportal.app.ai.model.AIProvider;
import java.time.LocalDateTime;

public class APIKeyResponse {

    private Long id;
    private AIProvider provider;
    private String keyName;
    private String maskedKey;
    private boolean active;
    private LocalDateTime createdAt;

    public APIKeyResponse(
            Long id,
            AIProvider provider,
            String keyName,
            String maskedKey,
            boolean active,
            LocalDateTime createdAt) {

        this.id = id;
        this.provider = provider;
        this.keyName = keyName;
        this.maskedKey = maskedKey;
        this.active = active;
        this.createdAt = createdAt;
    }

    public Long getId() { return id; }
    public AIProvider getProvider() { return provider; }
    public String getKeyName() { return keyName; }
    public String getMaskedKey() { return maskedKey; }
    public boolean isActive() { return active; }
    public LocalDateTime getCreatedAt() { return createdAt; }
}
