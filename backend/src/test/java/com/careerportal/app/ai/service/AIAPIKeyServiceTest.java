package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AddAPIKeyRequest;
import com.careerportal.app.ai.dto.APIKeyResponse;
import com.careerportal.app.ai.dto.UpdateAPIKeyRequest;
import com.careerportal.app.ai.model.AIAPIKey;
import com.careerportal.app.ai.model.AIProvider;
import com.careerportal.app.ai.repository.AIAPIKeyRepository;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.web.server.ResponseStatusException;

import java.util.Base64;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AIAPIKeyServiceTest {

    private AIAPIKeyRepository apiKeyRepository;
    private UserRepository userRepository;
    private ApiKeyEncryptionService encryptionService;
    private AIAPIKeyService service;

    @BeforeEach
    void setUp() {
        apiKeyRepository = mock(AIAPIKeyRepository.class);
        userRepository = mock(UserRepository.class);
        encryptionService = new ApiKeyEncryptionService(
                Base64.getEncoder().encodeToString(new byte[32]));
        service = new AIAPIKeyService(
                apiKeyRepository, userRepository, encryptionService);
    }

    @Test
    void storesEncryptedKeyAndReturnsOnlyMaskedValue() throws Exception {
        User user = mock(User.class);
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        when(apiKeyRepository.save(any(AIAPIKey.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        AddAPIKeyRequest request = new AddAPIKeyRequest();
        request.setProvider(AIProvider.OPENAI);
        request.setKeyName("Personal OpenAI");
        request.setApiKey("secret-api-key-1234");

        APIKeyResponse response = service.addAPIKey(
                "candidate@example.com", request);

        ArgumentCaptor<AIAPIKey> savedCaptor =
                ArgumentCaptor.forClass(AIAPIKey.class);
        verify(apiKeyRepository).save(savedCaptor.capture());
        AIAPIKey saved = savedCaptor.getValue();
        assertEquals("************1234", response.getMaskedKey());
        assertFalse(new ObjectMapper().writeValueAsString(response)
                .contains("secret-api-key-1234"));
        assertEquals("secret-api-key-1234",
                encryptionService.decrypt(saved.getEncryptedKey()));
        assertEquals(AIProvider.OPENAI, response.getProvider());
    }

    @Test
    void cannotUpdateKeyOwnedByAnotherUser() {
        User user = mock(User.class);
        when(user.getId()).thenReturn(7L);
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        when(apiKeyRepository.findByIdAndUser_Id(19L, 7L))
                .thenReturn(Optional.empty());
        UpdateAPIKeyRequest request = new UpdateAPIKeyRequest();
        request.setKeyName("renamed");

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.updateAPIKey(
                        "candidate@example.com", 19L, request));

        assertEquals(404, exception.getStatusCode().value());
        verify(apiKeyRepository).findByIdAndUser_Id(19L, 7L);
    }

    @Test
    void rejectsInvalidEncryptionConfigurationWithoutEchoingTheValue() {
        String invalidSecret = Base64.getEncoder().encodeToString(
                "short".getBytes(java.nio.charset.StandardCharsets.UTF_8));

        IllegalStateException exception = assertThrows(
                IllegalStateException.class,
                () -> new ApiKeyEncryptionService(invalidSecret));

        assertTrue(exception.getMessage().contains("AI_ENCRYPTION_SECRET"));
        assertFalse(exception.getMessage().contains(invalidSecret));
    }
}
