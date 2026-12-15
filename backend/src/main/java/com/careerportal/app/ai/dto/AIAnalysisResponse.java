
package com.careerportal.app.ai.dto;

public class AIAnalysisResponse {

    private String provider;
    private String model;
    private String result;

    public AIAnalysisResponse(
            String provider,
            String model,
            String result) {
        this.provider = provider;
        this.model = model;
        this.result = result;
    }

    public String getProvider() {
        return provider;
    }

    public String getModel() {
        return model;
    }

    public String getResult() {
        return result;
    }
}
