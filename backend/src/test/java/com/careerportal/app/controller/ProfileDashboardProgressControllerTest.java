package com.careerportal.app.controller;

import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.CandidateProfileDetailsResponse;
import com.careerportal.app.dto.CandidateProfileUpdateRequest;
import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.dto.ProgressSnapshotResponse;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.CandidateProfileService;
import com.careerportal.app.service.DashboardService;
import com.careerportal.app.service.ProgressTrackingService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = {
        CandidateProfileController.class,
        DashboardController.class,
        ProgressController.class
})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class ProfileDashboardProgressControllerTest {

    private static final String EMAIL = "candidate@example.com";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CandidateProfileService candidateProfileService;
    @MockitoBean
    private DashboardService dashboardService;
    @MockitoBean
    private ProgressTrackingService progressTrackingService;
    @MockitoBean
    private UserRepository userRepository;
    @MockitoBean
    private PasswordEncoder passwordEncoder;
    @MockitoBean
    private JwtService jwtService;

    @BeforeEach
    void authenticateCandidate() {
        User candidate = new User();
        candidate.setId(7L);
        candidate.setName("Alex Candidate");
        candidate.setEmail(EMAIL);
        candidate.setPassword("encoded-password");
        candidate.setRole(Role.CANDIDATE);
        when(jwtService.extractUsername("valid-token")).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(jwtService.isTokenValid(eq("valid-token"), any(UserDetails.class), anyInt()))
                .thenReturn(true);
    }

    @Test
    void fetchesProfileFromAuthenticatedIdentity() throws Exception {
        when(candidateProfileService.getMyCandidateProfile(EMAIL))
                .thenReturn(profileResponse("Alex Candidate"));

        mockMvc.perform(get("/api/candidates/profile")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.fullName").value("Alex Candidate"))
                .andExpect(jsonPath("$.role").value("CANDIDATE"))
                .andExpect(jsonPath("$.skills[0]").value("Java"));
    }

    @Test
    void updatesProfileWithoutAcceptingClientIdentityFields() throws Exception {
        when(candidateProfileService.updateMyCandidateProfile(
                eq(EMAIL), any(CandidateProfileUpdateRequest.class)))
                .thenReturn(profileResponse("Alex Updated"));

        mockMvc.perform(put("/api/candidates/profile")
                        .header("Authorization", "Bearer valid-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "id": 999,
                                  "email": "other@example.com",
                                  "role": "ADMIN",
                                  "fullName": "Alex Updated",
                                  "headline": "Backend Developer",
                                  "skills": ["Java"],
                                  "jobPreferences": {
                                    "targetRoles": ["Backend Engineer"],
                                    "preferredLocations": ["Remote"],
                                    "jobTypes": [],
                                    "remoteOnly": true
                                  }
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.email").value(EMAIL))
                .andExpect(jsonPath("$.role").value("CANDIDATE"))
                .andExpect(jsonPath("$.fullName").value("Alex Updated"));

        verify(candidateProfileService).updateMyCandidateProfile(
                eq(EMAIL), any(CandidateProfileUpdateRequest.class));
    }

    @Test
    void candidateProfileAuthorizationErrorsUseConsistentJsonResponses()
            throws Exception {
        when(candidateProfileService.getCandidateProfile(99L, EMAIL))
                .thenThrow(new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "You cannot access another candidate's profile."));
        when(candidateProfileService.getCandidateProfile(404L, EMAIL))
                .thenThrow(new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Candidate not found."));

        mockMvc.perform(get("/api/candidates/99/profile")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.status").value(403))
                .andExpect(jsonPath("$.error").value("Forbidden"))
                .andExpect(jsonPath("$.message")
                        .value("You cannot access another candidate's profile."));

        mockMvc.perform(get("/api/candidates/404/profile")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.error").value("Not Found"))
                .andExpect(jsonPath("$.message").value("Candidate not found."));
    }

    @Test
    void roleAuthorizationFailureUsesStandardJsonErrorResponse() throws Exception {
        User admin = new User();
        admin.setId(8L);
        admin.setName("Portal Admin");
        admin.setEmail(EMAIL);
        admin.setPassword("encoded-password");
        admin.setRole(Role.ADMIN);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(admin));

        mockMvc.perform(get("/api/candidates/profile")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.status").value(403))
                .andExpect(jsonPath("$.error").value("Forbidden"))
                .andExpect(jsonPath("$.message").value("Access is forbidden."));
    }

    @Test
    void loadsCandidateDashboardStatistics() throws Exception {
        DashboardResponse response = new DashboardResponse();
        response.setTotalResumes(2);
        response.setAppliedJobs(4);
        response.setSavedJobs(3);
        response.setLatestAtsScore(86.5);
        when(dashboardService.getCandidateDashboard(EMAIL)).thenReturn(response);

        mockMvc.perform(get("/api/dashboard/candidate")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalResumes").value(2))
                .andExpect(jsonPath("$.appliedJobs").value(4))
                .andExpect(jsonPath("$.savedJobs").value(3))
                .andExpect(jsonPath("$.latestAtsScore").value(86.5));
    }

    @Test
    void loadsProgressHistoryAndRequiresAuthentication() throws Exception {
        when(progressTrackingService.getProgress(EMAIL))
                .thenReturn(new ProgressSnapshotResponse(
                        List.of(),
                        List.of(),
                        List.of(),
                        List.of(),
                        List.of(new ProgressSnapshotResponse.CareerMilestone(
                                "Upload your first resume", 0, "0 resumes uploaded."))));

        mockMvc.perform(get("/api/progress")
                        .header("Authorization", "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.analysisHistory").isArray())
                .andExpect(jsonPath("$.careerMilestones[0].progress").value(0));
        verify(progressTrackingService).getProgress(EMAIL);

        mockMvc.perform(get("/api/progress"))
                .andExpect(status().isUnauthorized());
    }

    private CandidateProfileDetailsResponse profileResponse(String name) {
        return new CandidateProfileDetailsResponse(
                7L,
                name,
                EMAIL,
                "CANDIDATE",
                null,
                "Backend Developer",
                null,
                "Remote",
                new CandidateProfileData.JobPreferences(
                        List.of("Backend Engineer"),
                        List.of("Remote"),
                        List.of(),
                        true,
                        null),
                List.of("Java"),
                List.of(),
                List.of(),
                LocalDateTime.parse("2026-01-01T10:00:00"));
    }
}
