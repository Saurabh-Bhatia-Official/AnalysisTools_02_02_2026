
package com.careerportal.app.ai.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public class EvaluateInterviewAnswerRequest {

    @NotBlank
    @Size(max = 30)
    private String provider;

    @NotNull
    private Long apiKeyId;

    @NotBlank
    @Size(max = 200)
    private String model;

    @NotBlank
    @Size(max = 2000)
    private String question;

    @NotBlank
    @Size(min = 20, max = 10000)
    private String candidateAnswer;

    @Size(max = 200)
    private String targetRole;

    public String getProvider() {
        return provider;
    }

    public void setProvider(String provider) {
        this.provider = provider;
    }

    public Long getApiKeyId() {
        return apiKeyId;
    }

    public void setApiKeyId(Long apiKeyId) {
        this.apiKeyId = apiKeyId;
    }

    public String getModel() {
        return model;
    }

    public void setModel(String model) {
        this.model = model;
    }

    public String getQuestion() {
        return question;
    }

    public void setQuestion(String question) {
        this.question = question;
    }

    public String getCandidateAnswer() {
        return candidateAnswer;
    }

    public void setCandidateAnswer(String candidateAnswer) {
        this.candidateAnswer = candidateAnswer;
    }

    public String getTargetRole() {
        return targetRole;
    }

    public void setTargetRole(String targetRole) {
        this.targetRole = targetRole;
    }
}
