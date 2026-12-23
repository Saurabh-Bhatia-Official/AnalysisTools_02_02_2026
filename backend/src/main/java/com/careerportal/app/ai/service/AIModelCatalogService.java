package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIModelCatalogResponse;
import com.careerportal.app.ai.model.AIAPIKey;
import com.careerportal.app.ai.model.AIProvider;
import com.careerportal.app.ai.repository.AIAPIKeyRepository;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AIModelCatalogService {
    private static final Map<AIProvider, List<String>> MODELS = Map.of(
            AIProvider.OPENAI, List.of("gpt-4o-mini", "gpt-4o", "gpt-4.1-mini", "gpt-4.1"),
            AIProvider.GEMINI, List.of("gemini-2.5-flash", "gemini-2.5-pro", "gemini-2.0-flash"),
            AIProvider.ANTHROPIC, List.of("claude-3-5-sonnet-latest", "claude-3-5-haiku-latest", "claude-3-7-sonnet-latest"),
            AIProvider.META_LLAMA, List.of("llama-3.3-70b-versatile", "llama-3.1-8b-instant"),
            AIProvider.OLLAMA, List.of("llama3.2", "mistral", "qwen2.5:7b")
    );

    private static final Map<AIProvider, String> DISPLAY_NAMES = Map.of(
            AIProvider.OPENAI, "OpenAI",
            AIProvider.GEMINI, "Google Gemini",
            AIProvider.ANTHROPIC, "Anthropic Claude",
            AIProvider.META_LLAMA, "Meta Llama (Groq)",
            AIProvider.OLLAMA, "Ollama (Local)"
    );

    private final AIAPIKeyRepository apiKeys;
    private final UserRepository users;

    public AIModelCatalogService(AIAPIKeyRepository apiKeys, UserRepository users) {
        this.apiKeys = apiKeys;
        this.users = users;
    }

    @Transactional(readOnly = true)
    public List<AIModelCatalogResponse> listModels(String email, AIProvider filterProvider) {
        User user = users.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Authentication required."));
        Set<AIProvider> activeProviders = apiKeys.findAllByUser_IdAndActiveTrue(user.getId()).stream()
                .map(AIAPIKey::getProvider)
                .collect(Collectors.toSet());

        List<AIProvider> providers = filterProvider != null
                ? List.of(filterProvider)
                : List.of(AIProvider.values());
        return providers.stream()
                .map(provider -> new AIModelCatalogResponse(
                        provider.name(),
                        DISPLAY_NAMES.getOrDefault(provider, provider.name()),
                        provider != AIProvider.OLLAMA,
                        provider == AIProvider.OLLAMA || activeProviders.contains(provider),
                        MODELS.getOrDefault(provider, List.of())))
                .toList();
    }
}
