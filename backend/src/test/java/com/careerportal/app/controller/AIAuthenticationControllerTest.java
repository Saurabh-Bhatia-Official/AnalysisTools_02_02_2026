package com.careerportal.app.controller;

import com.careerportal.app.ai.dto.AIAnalysisHistoryResponse;
import com.careerportal.app.ai.controller.AIAnalysisController;
import com.careerportal.app.ai.controller.AIAnalysisHistoryController;
import com.careerportal.app.ai.service.AIAnalysisHistoryService;
import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.CandidateProfileDetailsResponse;
import com.careerportal.app.dto.CandidateProfileResponse;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.CandidateProfileService;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = {
        AIAnalysisController.class,
        AIAnalysisHistoryController.class,
        CandidateProfileController.class
})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class AIAuthenticationControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String VALID_TOKEN = "valid-token";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AIAnalysisHistoryService analysisHistoryService;

    @MockitoBean
    private CandidateProfileService candidateProfileService;

    @MockitoBean
    private UserRepository userRepository;

    @MockitoBean
    private PasswordEncoder passwordEncoder;

    @MockitoBean
    private JwtService jwtService;

    @BeforeEach
    void authenticateCandidateToken() {
        User user = new User();
        user.setId(7L);
        user.setName("Candidate");
        user.setEmail(EMAIL);
        user.setPassword("encoded-password");
        user.setRole(Role.CANDIDATE);

        when(jwtService.extractUsername(VALID_TOKEN)).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
        when(jwtService.isTokenValid(eq(VALID_TOKEN), any(UserDetails.class), anyInt()))
                .thenReturn(true);
    }

    @Test
    void sameValidJwtAuthenticatesHistoryAndAnalysisWithEmailPrincipal()
            throws Exception {
        when(analysisHistoryService.getHistory(EMAIL))
                .thenReturn(List.of(analysisResponse()));
        when(analysisHistoryService.analyzeResume(
                eq(EMAIL), any()))
                .thenReturn(analysisResponse());

        mockMvc.perform(get("/api/ai/analyses")
                        .header("Authorization", "Bearer " + VALID_TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(100));

        mockMvc.perform(post("/api/ai/resume/analyze")
                        .header("Authorization", "Bearer " + VALID_TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 9,
                                  "model": "gemini-2.5-flash",
                                  "resumeId": 42,
                                  "analysisType": "COMPLETE"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(100));

        verify(analysisHistoryService).getHistory(EMAIL);
        verify(analysisHistoryService).analyzeResume(eq(EMAIL), any());
    }

    @Test
    void protectedAnalysisRejectsMissingAndInvalidJwt() throws Exception {
        mockMvc.perform(post("/api/ai/resume/analyze")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isUnauthorized());

        when(jwtService.extractUsername("invalid-token"))
                .thenThrow(new IllegalArgumentException("Invalid JWT"));

        mockMvc.perform(post("/api/ai/resume/analyze")
                        .header("Authorization", "Bearer invalid-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void providerTemporaryFailureRemainsA502WithItsProviderReason()
            throws Exception {
        when(analysisHistoryService.analyzeResume(eq(EMAIL), any()))
                .thenThrow(new ResponseStatusException(
                        HttpStatus.BAD_GATEWAY,
                        "Gemini API returned HTTP 503"));

        mockMvc.perform(post("/api/ai/resume/analyze")
                        .header("Authorization", "Bearer " + VALID_TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 9,
                                  "model": "gemini-2.5-flash",
                                  "resumeId": 42,
                                  "analysisType": "COMPLETE"
                                }
                                """))
                .andExpect(status().isBadGateway())
                .andExpect(jsonPath("$.provider").value("Gemini"))
                .andExpect(jsonPath("$.providerStatusCode").value(503))
                .andExpect(jsonPath("$.retryable").value(true))
                .andExpect(jsonPath("$.message").value(
                        "Gemini API returned HTTP 503"));
    }

    @Test
    void providerAuthenticationAndValidationFailuresAreNotRetryable()
            throws Exception {
        when(analysisHistoryService.analyzeResume(eq(EMAIL), any()))
                .thenThrow(new ResponseStatusException(
                        HttpStatus.BAD_GATEWAY,
                        "Gemini API returned HTTP 401"))
                .thenThrow(new ResponseStatusException(
                        HttpStatus.BAD_GATEWAY,
                        "Gemini API returned HTTP 400"));

        for (int providerStatus : new int[] {401, 400}) {
            mockMvc.perform(post("/api/ai/resume/analyze")
                            .header("Authorization", "Bearer " + VALID_TOKEN)
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("""
                                    {
                                      "provider": "GEMINI",
                                      "apiKeyId": 9,
                                      "model": "gemini-2.5-flash",
                                      "resumeId": 42,
                                      "analysisType": "COMPLETE"
                                    }
                                    """))
                    .andExpect(status().isBadGateway())
                    .andExpect(jsonPath("$.providerStatusCode")
                            .value(providerStatus))
                    .andExpect(jsonPath("$.retryable").value(false));
        }
    }

    @Test
    void candidateProfileRoutesUseTheAuthenticatedPrincipal()
            throws Exception {
        when(candidateProfileService.getCandidateProfile(7L, EMAIL))
                .thenReturn(new CandidateProfileResponse(
                        7L, "Candidate", EMAIL, null));
        when(candidateProfileService.getMyCandidateProfile(EMAIL))
                .thenReturn(new CandidateProfileDetailsResponse(
                        7L,
                        "Candidate",
                        EMAIL,
                        "CANDIDATE",
                        null,
                        null,
                        null,
                        null,
                        CandidateProfileData.JobPreferences.empty(),
                        List.of(),
                        List.of(),
                        List.of(),
                        null));

        mockMvc.perform(get("/api/candidates/7/profile")
                        .header("Authorization", "Bearer " + VALID_TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7));

        mockMvc.perform(get("/api/candidates/profile")
                        .header("Authorization", "Bearer " + VALID_TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.email").value(EMAIL))
                .andExpect(jsonPath("$.role").value("CANDIDATE"));

        verify(candidateProfileService).getCandidateProfile(7L, EMAIL);
        verify(candidateProfileService).getMyCandidateProfile(EMAIL);
    }

    private AIAnalysisHistoryResponse analysisResponse() {
        return new AIAnalysisHistoryResponse(
                100L,
                42L,
                "resume.pdf",
                LocalDateTime.of(2026, 12, 16, 10, 0),
                "GEMINI",
                "gemini-2.5-flash",
                "{\"atsScore\":82}");
    }
}
