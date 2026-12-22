package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.GenerateInterviewResponse;
import com.careerportal.app.ai.dto.InterviewEvaluationResponse;
import com.careerportal.app.ai.service.InterviewPreparationService;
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
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(InterviewPreparationController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class InterviewPreparationControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String TOKEN = "interview-token";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private InterviewPreparationService interviewPreparationService;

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
    void generationEvaluationAndHistoryRequireAndUseAuthenticatedCandidate()
            throws Exception {
        when(interviewPreparationService.generateQuestions(eq(EMAIL), any()))
                .thenReturn(new GenerateInterviewResponse(
                        "TECHNICAL",
                        "Backend Engineer",
                        "GEMINI",
                        "gemini-2.5-flash",
                        List.of(new GenerateInterviewResponse.Question(
                                "question-1",
                                "TECHNICAL",
                                "How would you design a REST API?",
                                List.of("Resource modeling"),
                                "Discuss a practical design."))));
        InterviewEvaluationResponse evaluation = new InterviewEvaluationResponse(
                31L,
                "Describe a project challenge.",
                "I improved the service by reviewing its slow database queries.",
                82,
                90,
                "Relevant example with a clear action.",
                List.of("Add a measurable result."),
                LocalDateTime.of(2026, 12, 16, 10, 0),
                "GEMINI",
                "gemini-2.5-flash",
                "Backend Engineer");
        when(interviewPreparationService.evaluateAnswer(eq(EMAIL), any()))
                .thenReturn(evaluation);
        when(interviewPreparationService.getHistory(EMAIL))
                .thenReturn(List.of(evaluation));

        mockMvc.perform(post("/api/ai/interview/generate")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 4,
                                  "model": "gemini-2.5-flash",
                                  "resumeId": 9,
                                  "jobId": 12,
                                  "interviewType": "TECHNICAL",
                                  "numberOfQuestions": 5
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.questions[0].category")
                        .value("TECHNICAL"));

        mockMvc.perform(post("/api/ai/interview/evaluate")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "provider": "GEMINI",
                                  "apiKeyId": 4,
                                  "model": "gemini-2.5-flash",
                                  "question": "Describe a project challenge.",
                                  "candidateAnswer": "I improved a service by reviewing slow database queries.",
                                  "targetRole": "Backend Engineer"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.clarityScore").value(82))
                .andExpect(jsonPath("$.suggestions[0]")
                        .value("Add a measurable result."));

        mockMvc.perform(get("/api/ai/interview/history")
                        .header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(31));

        verify(interviewPreparationService).generateQuestions(eq(EMAIL), any());
        verify(interviewPreparationService).evaluateAnswer(eq(EMAIL), any());
        verify(interviewPreparationService).getHistory(EMAIL);
    }

    @Test
    void rejectsInterviewHistoryWithoutJwt() throws Exception {
        mockMvc.perform(get("/api/ai/interview/history"))
                .andExpect(status().isUnauthorized());
    }
}
