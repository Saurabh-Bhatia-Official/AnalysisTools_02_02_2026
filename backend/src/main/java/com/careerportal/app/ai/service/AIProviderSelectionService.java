
package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.AIResumeAnalysisRequest;
import com.careerportal.app.ai.dto.GeminiAnalysisRequest;
import com.careerportal.app.ai.dto.ResumeAnalysisRequest;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.Locale;

@Service
public class AIProviderSelectionService {

        private final GeminiAIService geminiAIService;
        private final OpenAIService openAIService;
        private final ClaudeAIService claudeAIService;
        private final GroqAIService groqAIService;

        public AIProviderSelectionService(
                        GeminiAIService geminiAIService,
                        OpenAIService openAIService,
                        ClaudeAIService claudeAIService,
                        GroqAIService groqAIService) {

                this.geminiAIService = geminiAIService;
                this.openAIService = openAIService;
                this.claudeAIService = claudeAIService;
                this.groqAIService = groqAIService;
        }

        public AIAnalysisResponse analyzeResume(
                        String email,
                        AIResumeAnalysisRequest request) {

                if (request.getProvider() == null ||
                                request.getProvider().isBlank()) {

                        throw new ResponseStatusException(
                                        HttpStatus.BAD_REQUEST,
                                        "AI provider is required.");
                }

                String provider = request.getProvider()
                                .trim()
                                .toUpperCase(Locale.ROOT);

                ResumeAnalysisRequest analysisRequest = new ResumeAnalysisRequest();

                analysisRequest.setApiKeyId(request.getApiKeyId());
                analysisRequest.setModel(request.getModel());
                analysisRequest.setResumeId(request.getResumeId());
                analysisRequest.setAnalysisType(request.getAnalysisType());
                analysisRequest.setJobDescription(request.getJobDescription());

                switch (provider) {

                        case "GEMINI":
                                return geminiAIService.analyzeResume(
                                                email, analysisRequest);

                        case "OPENAI":
                                return openAIService.analyzeResume(
                                                email, analysisRequest);

                        case "ANTHROPIC":
                                return claudeAIService.analyzeResume(
                                                email, analysisRequest);

                        case "META_LLAMA":
                                return groqAIService.analyzeResume(
                                                email, analysisRequest);

                        default:
                                throw new ResponseStatusException(
                                                HttpStatus.BAD_REQUEST,
                                                "Unsupported AI provider: " + provider);
                }
        }

        public AIAnalysisResponse generateAnalysis(
                        String email,
                        String provider,
                        Long apiKeyId,
                        String model,
                        String prompt) {

                if (provider == null || provider.isBlank()) {
                        throw new ResponseStatusException(
                                        HttpStatus.BAD_REQUEST,
                                        "AI provider is required");
                }

                if (prompt == null || prompt.isBlank()) {
                        throw new ResponseStatusException(
                                        HttpStatus.BAD_REQUEST,
                                        "Prompt cannot be empty");
                }

                String selectedProvider = provider.trim().toUpperCase(Locale.ROOT);

                switch (selectedProvider) {

                        case "GEMINI":
                                GeminiAnalysisRequest geminiRequest = new GeminiAnalysisRequest();

                                geminiRequest.setApiKeyId(apiKeyId);
                                geminiRequest.setModel(model);
                                geminiRequest.setPrompt(prompt);

                                return geminiAIService.generateAnalysis(
                                                email, geminiRequest);

                        case "OPENAI":
                                return openAIService.generatePrompt(
                                                email, apiKeyId, model, prompt);

                        case "ANTHROPIC":
                                return claudeAIService.generatePrompt(
                                                email, apiKeyId, model, prompt);

                        case "META_LLAMA":
                                return groqAIService.generatePrompt(
                                                email, apiKeyId, model, prompt);

                        default:
                                throw new ResponseStatusException(
                                                HttpStatus.BAD_REQUEST,
                                                "Unsupported AI provider: " + provider);
                }
        }

}
