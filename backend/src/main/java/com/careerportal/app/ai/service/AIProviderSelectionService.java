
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
        private final OllamaAIService ollamaAIService;
        private final ProviderResilienceService resilienceService;

        public AIProviderSelectionService(
                        GeminiAIService geminiAIService,
                        OpenAIService openAIService,
                        ClaudeAIService claudeAIService,
                        GroqAIService groqAIService,
                        OllamaAIService ollamaAIService,
                        ProviderResilienceService resilienceService) {

                this.geminiAIService = geminiAIService;
                this.openAIService = openAIService;
                this.claudeAIService = claudeAIService;
                this.groqAIService = groqAIService;
                this.ollamaAIService = ollamaAIService;
                this.resilienceService = resilienceService;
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
                                return resilienceService.execute(provider,
                                        () -> geminiAIService.analyzeResume(email, analysisRequest));

                        case "OPENAI":
                                return resilienceService.execute(provider,
                                        () -> openAIService.analyzeResume(email, analysisRequest));

                        case "ANTHROPIC":
                                return resilienceService.execute(provider,
                                        () -> claudeAIService.analyzeResume(email, analysisRequest));

                        case "META_LLAMA":
                                return resilienceService.execute(provider,
                                        () -> groqAIService.analyzeResume(email, analysisRequest));

                        case "OLLAMA":
                                return resilienceService.execute(provider,
                                        () -> ollamaAIService.analyzeResume(email, analysisRequest));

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

                                return resilienceService.execute(selectedProvider,
                                        () -> geminiAIService.generateAnalysis(email, geminiRequest));

                        case "OPENAI":
                                return resilienceService.execute(selectedProvider,
                                        () -> openAIService.generatePrompt(email, apiKeyId, model, prompt));

                        case "ANTHROPIC":
                                return resilienceService.execute(selectedProvider,
                                        () -> claudeAIService.generatePrompt(email, apiKeyId, model, prompt));

                        case "META_LLAMA":
                                return resilienceService.execute(selectedProvider,
                                        () -> groqAIService.generatePrompt(email, apiKeyId, model, prompt));

                        case "OLLAMA":
                                GeminiAnalysisRequest ollamaRequest = new GeminiAnalysisRequest();
                                ollamaRequest.setModel(model);
                                ollamaRequest.setPrompt(prompt);
                                return resilienceService.execute(selectedProvider,
                                        () -> ollamaAIService.generate(ollamaRequest));

                        default:
                                throw new ResponseStatusException(
                                                HttpStatus.BAD_REQUEST,
                                                "Unsupported AI provider: " + provider);
                }
        }

}
