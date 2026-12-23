
package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AddAPIKeyRequest;
import com.careerportal.app.ai.dto.APIKeyResponse;
import com.careerportal.app.ai.dto.UpdateAPIKeyRequest;
import com.careerportal.app.ai.model.AIAPIKey;
import com.careerportal.app.ai.repository.AIAPIKeyRepository;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@Service
public class AIAPIKeyService {

    private final AIAPIKeyRepository apiKeyRepository;
    private final UserRepository userRepository;
    private final ApiKeyEncryptionService encryptionService;

    public AIAPIKeyService(
            AIAPIKeyRepository apiKeyRepository,
            UserRepository userRepository,
            ApiKeyEncryptionService encryptionService) {

        this.apiKeyRepository = apiKeyRepository;
        this.userRepository = userRepository;
        this.encryptionService = encryptionService;
    }

    // Add API Key
    @Transactional
    public APIKeyResponse addAPIKey(
            String email,
            AddAPIKeyRequest request) {

        User user = getUser(email);

        if (request.getProvider() == com.careerportal.app.ai.model.AIProvider.OLLAMA) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Ollama uses the server-side local model configuration and does not require an API key.");
        }

        String apiKey = request.getApiKey().trim();

        AIAPIKey entity = new AIAPIKey();
        entity.setUser(user);
        entity.setProvider(request.getProvider());
        entity.setKeyName(request.getKeyName().trim());
        entity.setEncryptedKey(encryptionService.encrypt(apiKey));
        entity.setMaskedKey(maskAPIKey(apiKey));
        entity.setActive(true);

        AIAPIKey saved = apiKeyRepository.save(entity);

        return convertToResponse(saved);
    }

    // Get all API Keys of logged-in user
    @Transactional(readOnly = true)
    public List<APIKeyResponse> getAllAPIKeys(String email) {

        User user = getUser(email);

        return apiKeyRepository.findAllByUser_Id(user.getId())
                .stream()
                .map(this::convertToResponse)
                .toList();
    }

    // Update API Key
    @Transactional
    public APIKeyResponse updateAPIKey(
            String email,
            Long id,
            UpdateAPIKeyRequest request) {

        User user = getUser(email);

        AIAPIKey entity = getOwnedAPIKey(id, user.getId());

        if (request.getKeyName() != null
                && !request.getKeyName().isBlank()) {
            entity.setKeyName(request.getKeyName().trim());
        }

        if (request.getApiKey() != null
                && !request.getApiKey().isBlank()) {

            String apiKey = request.getApiKey().trim();

            entity.setEncryptedKey(encryptionService.encrypt(apiKey));
            entity.setMaskedKey(maskAPIKey(apiKey));
        }

        return convertToResponse(apiKeyRepository.save(entity));
    }

    // Activate API Key
    @Transactional
    public APIKeyResponse activateAPIKey(String email, Long id) {

        User user = getUser(email);
        AIAPIKey entity = getOwnedAPIKey(id, user.getId());

        entity.setActive(true);

        return convertToResponse(apiKeyRepository.save(entity));
    }

    // Deactivate API Key
    @Transactional
    public APIKeyResponse deactivateAPIKey(String email, Long id) {

        User user = getUser(email);
        AIAPIKey entity = getOwnedAPIKey(id, user.getId());

        entity.setActive(false);

        return convertToResponse(apiKeyRepository.save(entity));
    }

    // Delete API Key
    @Transactional
    public void deleteAPIKey(String email, Long id) {

        User user = getUser(email);
        AIAPIKey entity = getOwnedAPIKey(id, user.getId());

        apiKeyRepository.delete(entity);
    }

    private User getUser(String email) {

        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "User not found"));
    }

    private AIAPIKey getOwnedAPIKey(Long id, Long userId) {

        return apiKeyRepository.findByIdAndUser_Id(id, userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "API key not found"));
    }

    private String maskAPIKey(String apiKey) {

        if (apiKey.length() <= 4) {
            return "****";
        }

        return "************"
                + apiKey.substring(apiKey.length() - 4);
    }

    private APIKeyResponse convertToResponse(AIAPIKey entity) {

        return new APIKeyResponse(
                entity.getId(),
                entity.getProvider(),
                entity.getKeyName(),
                entity.getMaskedKey(),
                entity.isActive(),
                entity.getCreatedAt()
        );
    }
}
