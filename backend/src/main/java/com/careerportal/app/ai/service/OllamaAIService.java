package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.GeminiAnalysisRequest;
import com.careerportal.app.ai.dto.ResumeAnalysisRequest;
import com.careerportal.app.service.ResumeParsingService;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.JsonNode;
import java.io.IOException;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.server.ResponseStatusException;

@Service
public class OllamaAIService {
    private final ResumeParsingService resumeParsingService;
    private final UserRepository userRepository;
    private final RestClient restClient;
    private final String baseUrl;

    public OllamaAIService(ResumeParsingService resumeParsingService, UserRepository userRepository,
            @Value("${app.ai.ollama.base-url:http://localhost:11434}") String baseUrl) {
        this.resumeParsingService = resumeParsingService;
        this.userRepository = userRepository;
        this.baseUrl = baseUrl.replaceAll("/+$", "");
        this.restClient = AIHttpClientFactory.create();
    }

    public AIAnalysisResponse analyzeResume(String email, ResumeAnalysisRequest request) {
        String resume;
        Long userId = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED,
                        "Authentication required.")).getId();
        try { resume = resumeParsingService.extractResumeText(request.getResumeId(), userId); }
        catch (IOException exception) {
            throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR, "Unable to read uploaded resume.");
        }
        if (resume == null || resume.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Resume contains no readable text.");
        }
        String prompt = "Return a valid JSON object with analysisType, atsScore (0-100), scoreExplanation, strengths, weaknesses, missingSkills, suggestions, and summary. Do not invent resume facts.\n"
                + "Analysis type: " + request.getAnalysisType() + "\nJob description:\n"
                + (request.getJobDescription() == null ? "" : request.getJobDescription())
                + "\nResume:\n" + resume;
        return generate(request.getModel(), prompt);
    }

    public AIAnalysisResponse generate(GeminiAnalysisRequest request) {
        return generate(request.getModel(), request.getPrompt());
    }

    public AIAnalysisResponse generate(String model, String prompt) {
        if (model == null || !model.matches("[a-zA-Z0-9._:-]{1,120}")) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid Ollama model name.");
        }
        try {
            JsonNode response = restClient.post().uri(baseUrl + "/api/generate")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("model", model, "prompt", prompt, "stream", false))
                    .retrieve().body(JsonNode.class);
            String text = response == null ? null : response.path("response").asText(null);
            if (text == null || text.isBlank()) throw new IllegalStateException("Ollama returned no text response.");
            return new AIAnalysisResponse("OLLAMA", model, text);
        } catch (RestClientResponseException exception) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
                    "Ollama API returned HTTP " + exception.getStatusCode().value());
        } catch (RuntimeException exception) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "Ollama analysis failed.");
        }
    }
}
