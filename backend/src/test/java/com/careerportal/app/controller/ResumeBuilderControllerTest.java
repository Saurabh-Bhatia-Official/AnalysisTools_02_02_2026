package com.careerportal.app.controller;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Project;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.ResumeBuilderService;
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

import java.util.List;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ResumeBuilderController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class ResumeBuilderControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String TOKEN = "resume-builder-token";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ResumeBuilderService resumeBuilderService;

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
    void getsAndSavesAuthenticatedCandidateDraft() throws Exception {
        ResumeBuilderDraftDto draft = draft();
        when(resumeBuilderService.getDraft(EMAIL))
                .thenReturn(ResumeBuilderDraftDto.empty());
        when(resumeBuilderService.saveDraft(eq(EMAIL), any()))
                .thenReturn(draft);

        mockMvc.perform(get("/api/resume-builder/draft")
                        .header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.projects").isArray());

        mockMvc.perform(put("/api/resume-builder/draft")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "fullName": "Jordan Candidate",
                                  "targetRole": "Platform Engineer",
                                  "email": "jordan@example.com",
                                  "skills": ["Java"],
                                  "experiences": [],
                                  "education": [],
                                  "projects": [
                                    {
                                      "name": "Deployment Portal",
                                      "role": "Creator",
                                      "period": "2025",
                                      "description": "Automated deployments.",
                                      "technologies": ["Java", "Docker"]
                                    }
                                  ]
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.projects[0].name")
                        .value("Deployment Portal"))
                .andExpect(jsonPath("$.projects[0].technologies[1]")
                        .value("Docker"));

        verify(resumeBuilderService).getDraft(EMAIL);
        verify(resumeBuilderService).saveDraft(eq(EMAIL), any());
    }

    @Test
    void requiresJwtAndValidResumeSections() throws Exception {
        mockMvc.perform(get("/api/resume-builder/draft"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(put("/api/resume-builder/draft")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "experiences": [
                                    {
                                      "title": "",
                                      "company": "Example Co",
                                      "period": "2022-2025"
                                    }
                                  ]
                                }
                                """))
                .andExpect(status().isBadRequest());
    }

    @Test
    void downloadsPdfForAuthenticatedCandidate() throws Exception {
        when(resumeBuilderService.generatePdf(EMAIL))
                .thenReturn(new byte[] {0x25, 0x50, 0x44, 0x46});

        mockMvc.perform(get("/api/resume-builder/draft/pdf")
                        .header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_PDF))
                .andExpect(header().string(
                        "Content-Disposition",
                        org.hamcrest.Matchers.containsString("resume.pdf")));

        verify(resumeBuilderService).generatePdf(EMAIL);
    }

    private ResumeBuilderDraftDto draft() {
        return new ResumeBuilderDraftDto(
                "Jordan Candidate",
                "Platform Engineer",
                "jordan@example.com",
                "",
                "",
                "",
                List.of("Java"),
                List.of(),
                List.of(),
                List.of(new Project(
                        "Deployment Portal",
                        "Creator",
                        "2025",
                        "Automated deployments.",
                        List.of("Java", "Docker"))));
    }
}
