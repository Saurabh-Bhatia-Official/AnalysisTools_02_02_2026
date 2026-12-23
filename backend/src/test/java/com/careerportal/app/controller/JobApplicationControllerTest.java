package com.careerportal.app.controller;

import com.careerportal.app.dto.AdminApplicationResponse;
import com.careerportal.app.dto.ApplicationResponse;
import com.careerportal.app.dto.ApplicationHistoryResponse;
import com.careerportal.app.dto.JobRequest;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.ApplicationService;
import com.careerportal.app.service.JobMatchService;
import com.careerportal.app.service.JobService;

import java.util.List;
import java.util.Optional;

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

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = {JobController.class, ApplicationController.class})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class JobApplicationControllerTest {

    private static final String CANDIDATE_EMAIL = "candidate@example.com";
    private static final String ADMIN_EMAIL = "admin@example.com";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private JobService jobService;

    @MockitoBean
    private ApplicationService applicationService;

    @MockitoBean
    private JobMatchService jobMatchService;

    @MockitoBean
    private UserRepository userRepository;

    @MockitoBean
    private PasswordEncoder passwordEncoder;

    @MockitoBean
    private JwtService jwtService;

    @BeforeEach
    void authenticateCandidate() {
        authenticate("candidate-token", candidateUser());
    }

    @Test
    void candidateSearchUsesPublishedSearchRouteAndJobDto() throws Exception {
        when(jobService.searchJobs(
                eq("Flutter"),
                eq("Remote"),
                isNull(),
                isNull(),
                eq(List.of("Dart")),
                eq(31L),
                eq(CANDIDATE_EMAIL)))
                .thenReturn(List.of(jobResponse()));

        mockMvc.perform(get("/api/jobs/search")
                        .header("Authorization", "Bearer candidate-token")
                        .param("keyword", "Flutter")
                        .param("location", "Remote")
                        .param("skills", "Dart")
                        .param("resumeId", "31"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(42))
                .andExpect(jsonPath("$[0].jobType").value("FULL_TIME"))
                .andExpect(jsonPath("$[0].requiredSkills[0]").value("Dart"))
                .andExpect(jsonPath("$[0].matchedSkills[0]").value("Dart"))
                .andExpect(jsonPath("$[0].matchPercentage").value(50));
    }

    @Test
    void candidateCanLoadPublishedJobDetails() throws Exception {
        when(jobService.getJobById(42L, CANDIDATE_EMAIL, null))
                .thenReturn(jobResponse());

        mockMvc.perform(get("/api/jobs/42")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Flutter Engineer"));
    }

    @Test
    void candidateCanSaveListAndUnsaveJobs() throws Exception {
        when(jobService.saveJob(42L, CANDIDATE_EMAIL))
                .thenReturn(savedJobResponse());
        when(jobService.getSavedJobs(CANDIDATE_EMAIL, null))
                .thenReturn(List.of(savedJobResponse()));

        mockMvc.perform(post("/api/jobs/42/save")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isSaved").value(true));

        mockMvc.perform(get("/api/jobs/saved")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(42))
                .andExpect(jsonPath("$[0].isSaved").value(true));

        mockMvc.perform(delete("/api/jobs/42/save")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isNoContent());

        verify(jobService).unsaveJob(42L, CANDIDATE_EMAIL);
    }

    @Test
    void savedJobRoutesRejectAdministrators() throws Exception {
        authenticate("admin-token", adminUser());

        mockMvc.perform(get("/api/jobs/saved")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isForbidden());

        mockMvc.perform(post("/api/jobs/42/save")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isForbidden());
    }

    @Test
    void savedJobRoutesRequireJwtAuthentication() throws Exception {
        mockMvc.perform(get("/api/jobs/saved"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void candidateApplyRequestMapsResumeAndApplicationDtos() throws Exception {
        Application application = new Application();
        ApplicationResponse response = new ApplicationResponse(
                91L, "APPLIED", null, 31L, jobResponse());
        when(applicationService.applyForJob(42L, 31L, null, CANDIDATE_EMAIL))
                .thenReturn(application);
        when(jobMatchService.toCandidateApplication(application)).thenReturn(response);

        mockMvc.perform(post("/api/applications/jobs/42")
                        .header("Authorization", "Bearer candidate-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"resumeId\":31}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(91))
                .andExpect(jsonPath("$.resumeId").value(31))
                .andExpect(jsonPath("$.job.id").value(42));
    }

    @Test
    void myApplicationsReturnsApplicationDtoCollection() throws Exception {
        Application application = new Application();
        when(applicationService.getMyApplications(CANDIDATE_EMAIL))
                .thenReturn(List.of(application));
        when(jobMatchService.toCandidateApplication(application))
                .thenReturn(new ApplicationResponse(
                        91L, "APPLIED", null, 31L, jobResponse()));

        mockMvc.perform(get("/api/applications/my-applications")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(91))
                .andExpect(jsonPath("$[0].job.id").value(42))
                .andExpect(jsonPath("$[0].candidate").doesNotExist());
    }

    @Test
    void candidateCanLoadApplicationHistory() throws Exception {
        when(applicationService.getApplicationHistory(91L, CANDIDATE_EMAIL))
                .thenReturn(List.of(new ApplicationHistoryResponse(
                        1L,
                        91L,
                        "APPLIED",
                        "UNDER_REVIEW",
                        3L,
                        "Alex Admin",
                        "ADMIN",
                        java.time.LocalDateTime.parse("2026-12-22T10:00:00"),
                        31L,
                        java.time.LocalDateTime.parse("2026-12-20T09:00:00"))));

        mockMvc.perform(get("/api/applications/91/history")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].previousStatus").value("APPLIED"))
                .andExpect(jsonPath("$[0].newStatus").value("UNDER_REVIEW"))
                .andExpect(jsonPath("$[0].changedByName").value("Alex Admin"))
                .andExpect(jsonPath("$[0].resumeVersionId").value(31));
    }

    @Test
    void candidateCanWithdrawApplicationThroughTheProtectedRoute() throws Exception {
        Application application = new Application();
        ApplicationResponse response = new ApplicationResponse(
                91L, "WITHDRAWN", null, 31L, jobResponse());
        when(applicationService.withdrawApplication(91L, CANDIDATE_EMAIL))
                .thenReturn(application);
        when(jobMatchService.toCandidateApplication(application)).thenReturn(response);

        mockMvc.perform(patch("/api/applications/91/withdraw")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("WITHDRAWN"));
    }

    @Test
    void adminCannotUseCandidateWithdrawalRoute() throws Exception {
        authenticate("admin-token", adminUser());

        mockMvc.perform(patch("/api/applications/91/withdraw")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isForbidden());
    }

    @Test
    void candidateCannotCreateAnAdminJob() throws Exception {
        mockMvc.perform(post("/api/jobs")
                        .header("Authorization", "Bearer candidate-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(jobRequestJson()))
                .andExpect(status().isForbidden());
    }

    @Test
    void adminCanCreateAndDeleteAnOwnedJob() throws Exception {
        authenticate("admin-token", adminUser());
        when(jobService.createJob(any(JobRequest.class), eq(ADMIN_EMAIL)))
                .thenReturn(jobResponse());

        mockMvc.perform(post("/api/jobs")
                        .header("Authorization", "Bearer admin-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(jobRequestJson()))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(42))
                .andExpect(jsonPath("$.status").value("DRAFT"));

        mockMvc.perform(delete("/api/jobs/42")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isNoContent());

        verify(jobService).deleteJob(42L, ADMIN_EMAIL);
    }

    @Test
    void adminCanUpdateAndPublishAnOwnedJob() throws Exception {
        authenticate("admin-token", adminUser());
        when(jobService.updateJob(eq(42L), any(JobRequest.class), eq(ADMIN_EMAIL)))
                .thenReturn(jobResponse());
        when(jobService.publishJob(42L, ADMIN_EMAIL)).thenReturn(jobResponse());

        mockMvc.perform(put("/api/jobs/42")
                        .header("Authorization", "Bearer admin-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(jobRequestJson()))
                .andExpect(status().isOk());

        mockMvc.perform(put("/api/jobs/42/publish")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isOk());
    }

    private void authenticate(String token, User user) {
        when(jwtService.extractUsername(token)).thenReturn(user.getEmail());
        when(userRepository.findByEmail(user.getEmail()))
                .thenReturn(Optional.of(user));
        when(jwtService.isTokenValid(eq(token), any(UserDetails.class), anyInt()))
                .thenReturn(true);
    }

    private User candidateUser() {
        return user(7L, CANDIDATE_EMAIL, Role.CANDIDATE);
    }

    private User adminUser() {
        return user(3L, ADMIN_EMAIL, Role.ADMIN);
    }

    private User user(Long id, String email, Role role) {
        User user = new User();
        user.setId(id);
        user.setName(role == Role.ADMIN ? "Alex Admin" : "Alex Candidate");
        user.setEmail(email);
        user.setPassword("encoded-password");
        user.setRole(role);
        return user;
    }

    private JobResponse jobResponse() {
        return new JobResponse(
                42L,
                "Flutter Engineer",
                "Career Portal",
                "Remote",
                "FULL_TIME",
                "Remote",
                "80000 - 100000",
                80000.0,
                100000.0,
                "Build and maintain mobile applications.",
                List.of("Dart", "Flutter"),
                List.of("Dart"),
                List.of("Flutter"),
                50,
                null,
                false,
                false,
                null,
                "DRAFT",
                "Mid");
    }

    private JobResponse savedJobResponse() {
        return new JobResponse(
                42L,
                "Flutter Engineer",
                "Career Portal",
                "Remote",
                "FULL_TIME",
                "Remote",
                "80000 - 100000",
                80000.0,
                100000.0,
                "Build and maintain mobile applications.",
                List.of("Dart", "Flutter"),
                List.of("Dart"),
                List.of("Flutter"),
                50,
                null,
                true,
                false,
                null,
                "PUBLISHED",
                "Mid");
    }

    private String jobRequestJson() {
        return """
                {
                  "title": "Flutter Engineer",
                  "description": "Build and maintain mobile applications.",
                  "companyName": "Career Portal",
                  "location": "Remote",
                  "employmentType": "FULL_TIME",
                  "experienceLevel": "Mid",
                  "salaryMin": 80000,
                  "salaryMax": 100000,
                  "requiredSkills": ["Dart", "Flutter"]
                }
                """;
    }
}
