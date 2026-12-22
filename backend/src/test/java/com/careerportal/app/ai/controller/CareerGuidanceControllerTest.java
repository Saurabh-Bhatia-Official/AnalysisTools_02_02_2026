package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.CareerGuidanceResponse;
import com.careerportal.app.ai.service.CareerGuidanceService;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(CareerGuidanceController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class CareerGuidanceControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String TOKEN = "career-guidance-token";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CareerGuidanceService careerGuidanceService;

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

        when(jwtService.extractUsername(TOKEN)).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
        when(jwtService.isTokenValid(eq(TOKEN), any(UserDetails.class), anyInt()))
                .thenReturn(true);
    }

    @Test
    void generatesGuidanceForAuthenticatedCandidate() throws Exception {
        when(careerGuidanceService.generateGuidance(eq(EMAIL), any()))
                .thenReturn(new CareerGuidanceResponse(
                        "Platform Engineer",
                        "Add cloud skills to your backend background.",
                        List.of(new CareerGuidanceResponse.CareerPathRecommendation(
                                "Platform Engineer",
                                "Builds on current backend experience.",
                                87,
                                List.of("Build a deployment project."))),
                        List.of(),
                        List.of("Cloud architecture"),
                        List.of(new CareerGuidanceResponse.RoadmapPhase(
                                "Cloud foundations",
                                "4 weeks",
                                "Deploy a small service.",
                                List.of("Cloud architecture"),
                                List.of("Create a deployment pipeline."))),
                        "GEMINI",
                        "gemini-2.5-flash",
                        LocalDateTime.of(2026, 12, 16, 10, 0)));

        mockMvc.perform(post("/api/ai/career-guidance")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 14,
                                  "model": "gemini-2.5-flash",
                                  "targetRole": "Platform Engineer"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.careerPaths[0].fitScore").value(87))
                .andExpect(jsonPath("$.learningRoadmap[0].title")
                        .value("Cloud foundations"));

        verify(careerGuidanceService).generateGuidance(eq(EMAIL), any());
    }

    @Test
    void requiresJwtAndValidProviderConfiguration() throws Exception {
        String request = """
                {
                  "provider": "GEMINI",
                  "apiKeyId": 14,
                  "model": "gemini-2.5-flash"
                }
                """;
        mockMvc.perform(post("/api/ai/career-guidance")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(request))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(post("/api/ai/career-guidance")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 14
                                }
                                """))
                .andExpect(status().isBadRequest());
    }
}
