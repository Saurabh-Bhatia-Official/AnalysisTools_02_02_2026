
package com.careerportal.app.ai.dto;

import com.careerportal.app.ai.model.AIProvider;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public class AddAPIKeyRequest {

    @NotNull
    private AIProvider provider;

    @NotBlank
    @Size(max = 100)
    private String keyName;

    @NotBlank
    private String apiKey;

    public AIProvider getProvider() {
        return provider;
    }

    public void setProvider(AIProvider provider) {
        this.provider = provider;
    }

    public String getKeyName() {
        return keyName;
    }

    public void setKeyName(String keyName) {
        this.keyName = keyName;
    }

    public String getApiKey() {
        return apiKey;
    }

    public void setApiKey(String apiKey) {
        this.apiKey = apiKey;
    }
}
