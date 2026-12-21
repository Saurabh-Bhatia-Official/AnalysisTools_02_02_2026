
package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.GeminiAnalysisRequest;
import com.careerportal.app.ai.dto.ResumeAnalysisRequest;
import com.careerportal.app.ai.dto.AIAnalysisResponse;

import com.careerportal.app.ai.model.AIAPIKey;
import com.careerportal.app.ai.model.AIProvider;

import com.careerportal.app.ai.repository.AIAPIKeyRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeParsingService;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;

import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.Locale;

@Service
public class GeminiAIService {

    private final AIAPIKeyRepository apiKeyRepository;
    private final ApiKeyEncryptionService encryptionService;
    private final ObjectMapper objectMapper;
    private final RestClient restClient;
    private final UserRepository userRepository;
    private final ResumeParsingService resumeParsingService;

    public GeminiAIService(
            AIAPIKeyRepository apiKeyRepository,
            ApiKeyEncryptionService encryptionService,
            ObjectMapper objectMapper,
            UserRepository userRepository,
            ResumeParsingService resumeParsingService) {

        this.apiKeyRepository = apiKeyRepository;
        this.encryptionService = encryptionService;
        this.objectMapper = objectMapper;
        this.userRepository = userRepository;
        this.resumeParsingService = resumeParsingService;

        this.restClient = RestClient.builder().build();
    }

    public AIAnalysisResponse generateAnalysis(
            String email,
            GeminiAnalysisRequest request) {

        AIAPIKey apiKey = getValidGeminiKey(
                email,
                request.getApiKeyId()
        );

        String prompt = request.getPrompt();

        if (prompt == null || prompt.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Prompt cannot be empty"
            );
        }

        return callGemini(
                apiKey,
                request.getModel(),
                prompt
        );
    }

    public AIAnalysisResponse analyzeResume(
            String email,
            ResumeAnalysisRequest request) {

        Set<String> allowedTypes = Set.of(
                "COMPLETE",
                "ATS_SCORE",
                "STRENGTHS",
                "WEAKNESSES",
                "MISSING_SKILLS",
                "IMPROVEMENTS"
        );

        if (request.getAnalysisType() == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Analysis type is required"
            );
        }

        String analysisType = request.getAnalysisType()
                .trim()
                .toUpperCase(Locale.ROOT);

        if (!allowedTypes.contains(analysisType)) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid analysis type"
            );
        }

        // Verify API key belongs to logged-in user.
        AIAPIKey apiKey = getValidGeminiKey(
                email,
                request.getApiKeyId()
        );

        // Extract actual uploaded resume text.
        String resumeText;

        try {
            resumeText = resumeParsingService.extractResumeText(
                    request.getResumeId(),
                    getUserId(email)
            );

        } catch (IOException exception) {

            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Unable to read uploaded resume"
            );
        }

        if (resumeText == null || resumeText.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Resume contains no readable text"
            );
        }

        String prompt = buildResumePrompt(
                resumeText,
                analysisType,
                request.getJobDescription()
        );

        return callGemini(
                apiKey,
                request.getModel(),
                prompt
        );
    }

    private String buildResumePrompt(
            String resumeText,
            String analysisType,
            String jobDescription) {

        StringBuilder prompt = new StringBuilder();

        prompt.append("""
                You are an expert Resume Analyzer and ATS evaluator.

                Analyze the candidate resume provided below.

                IMPORTANT RULES:
                1. Use only information available in the resume.
                2. Never invent candidate skills or experience.
                3. Give honest and practical feedback.
                4. Do not assume missing information.
                5. Evaluate the resume fairly.
                6. Return valid JSON only.
                7. Do not use Markdown code fences.

                Return this JSON structure:

                {
                  "analysisType": "",
                  "atsScore": null,
                  "scoreExplanation": "",
                  "strengths": [],
                  "weaknesses": [],
                  "missingSkills": [],
                  "suggestions": [],
                  "summary": ""
                }

                ATS score must be between 0 and 100.
                """);

        prompt.append("\nSELECTED ANALYSIS TYPE: ")
                .append(analysisType);

        if (jobDescription != null
                && !jobDescription.isBlank()) {

            prompt.append("\nJOB DESCRIPTION:\n")
                    .append(jobDescription);
        }

        prompt.append("\nCANDIDATE RESUME:\n")
                .append(resumeText);

        prompt.append("""

                Return only the JSON analysis.
                For analysis types other than COMPLETE,
                focus on the selected analysis.
                If ATS score is not requested, set atsScore to null.
                If a section is not requested, return an empty array.
                """);

        return prompt.toString();
    }

    private AIAPIKey getValidGeminiKey(
            String email,
            Long apiKeyId) {

        if (apiKeyId == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "API key ID is required"
            );
        }

        Long userId = getUserId(email);

        AIAPIKey apiKey = apiKeyRepository
                .findByIdAndUser_Id(apiKeyId, userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "API key not found"
                ));

        if (apiKey.getProvider() != AIProvider.GEMINI) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Selected API key is not a Gemini key"
            );
        }

        if (!apiKey.isActive()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Selected API key is inactive"
            );
        }

        return apiKey;
    }

    private AIAnalysisResponse callGemini(
            AIAPIKey apiKey,
            String model,
            String prompt) {

        if (model == null
                || !model.matches("[a-zA-Z0-9._-]{1,100}")) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid Gemini model name"
            );
        }

        String secret = encryptionService.decrypt(
                apiKey.getEncryptedKey()
        );

        String url =
                "https://generativelanguage.googleapis.com/v1beta/models/"
                + model + ":generateContent";

        try {

            Map<String, Object> body = Map.of(
                    "contents", List.of(
                            Map.of(
                                    "parts", List.of(
                                            Map.of("text", prompt)
                                    )
                            )
                    )
            );

            JsonNode response = restClient.post()
                    .uri(url)
                    .contentType(MediaType.APPLICATION_JSON)
                    .header("x-goog-api-key", secret)
                    .body(body)
                    .retrieve()
                    .body(JsonNode.class);

            JsonNode textNode = response == null
                    ? null
                    : response.path("candidates")
                            .path(0)
                            .path("content")
                            .path("parts")
                            .path(0)
                            .path("text");

            if (textNode == null || !textNode.isTextual()) {
                throw new IllegalStateException(
                        "Gemini returned no text response"
                );
            }

            return new AIAnalysisResponse(
                    "GEMINI",
                    model,
                    textNode.asText()
            );

        } catch (RestClientResponseException exception) {

            System.err.println(
                    "Gemini HTTP Status: "
                    + exception.getStatusCode().value()
            );

            // Do not log API keys or request headers.
            System.err.println(
                    "Gemini Error Response: "
                    + exception.getResponseBodyAsString()
            );

            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "Gemini API returned HTTP "
                    + exception.getStatusCode().value()
            );

        } catch (Exception exception) {

            System.err.println(
                    "Gemini Error Type: "
                    + exception.getClass().getSimpleName()
            );

            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "Gemini analysis failed"
            );
        }
    }

    private Long getUserId(String email) {

        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "User not found"
                ))
                .getId();
    }
}
