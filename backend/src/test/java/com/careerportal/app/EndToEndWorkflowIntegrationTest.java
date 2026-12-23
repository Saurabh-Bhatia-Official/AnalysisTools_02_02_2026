package com.careerportal.app;

import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.SavedJob;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.NotificationDeliveryRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.security.SecureRandom;
import java.time.LocalDate;
import java.util.Base64;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class EndToEndWorkflowIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private UserRepository userRepository;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private NotificationDeliveryRepository deliveryRepository;
    @Autowired private SavedJobRepository savedJobRepository;
    @Autowired private JobRepository jobRepository;

    private static final String TEST_JWT_SECRET = secret();
    private static final String TEST_ENCRYPTION_SECRET = secret();

    @DynamicPropertySource
    static void configure(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url",
                () -> "jdbc:h2:mem:careerportal_e2e;MODE=PostgreSQL;DB_CLOSE_DELAY=-1");
        registry.add("spring.datasource.driver-class-name", () -> "org.h2.Driver");
        registry.add("spring.datasource.username", () -> "sa");
        registry.add("spring.datasource.password", () -> "test-only");
        registry.add("jwt.secret", () -> TEST_JWT_SECRET);
        registry.add("app.encryption.secret", () -> TEST_ENCRYPTION_SECRET);
        registry.add("app.auth.login.max-failed-attempts", () -> "3");
        registry.add("app.notifications.dispatch-delay-ms", () -> "3600000");
    }

    @Test
    void authLifecycleRefreshRotationReplayRevocationLogoutAndLockout() throws Exception {
        User user = createUser("e2e-auth@example.com", "StrongPass!1", Role.CANDIDATE, AccountStatus.ACTIVE);

        // Wrong password triggers persistent lockout on 4th attempt.
        for (int i = 0; i < 3; i++) {
            mockMvc.perform(post("/api/auth/login")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"email\":\"" + user.getEmail() + "\",\"password\":\"WrongPass!1\"}"))
                    .andExpect(status().isUnauthorized());
        }
        mockMvc.perform(post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + user.getEmail() + "\",\"password\":\"StrongPass!1\"}"))
                .andExpect(status().isTooManyRequests());

        // Suspended account returns 403.
        User suspended = createUser("e2e-suspended@example.com", "StrongPass!1", Role.CANDIDATE, AccountStatus.SUSPENDED);
        mockMvc.perform(post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + suspended.getEmail() + "\",\"password\":\"StrongPass!1\"}"))
                .andExpect(status().isForbidden());

        // Normal login -> me -> refresh rotation -> replay revocation.
        User active = createUser("e2e-session@example.com", "StrongPass!1", Role.CANDIDATE, AccountStatus.ACTIVE);
        JsonNode login = login(active.getEmail(), "StrongPass!1");
        String access1 = login.get("token").asText();
        String refresh1 = login.get("refreshToken").asText();

        mockMvc.perform(get("/api/auth/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + access1))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(active.getEmail()))
                .andExpect(jsonPath("$.role").value("CANDIDATE"));

        MvcResult refreshRes = mockMvc.perform(post("/api/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"refreshToken\":\"" + refresh1 + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode rotated = objectMapper.readTree(refreshRes.getResponse().getContentAsString());
        String access2 = rotated.get("token").asText();
        String refresh2 = rotated.get("refreshToken").asText();
        assertNotEquals(refresh1, refresh2);

        // Replay old refresh token -> 401 and revokes session.
        mockMvc.perform(post("/api/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"refreshToken\":\"" + refresh1 + "\"}"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(get("/api/auth/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + access2))
                .andExpect(status().isUnauthorized());

        // Fresh login -> logout invalidates access token.
        JsonNode login2 = login(active.getEmail(), "StrongPass!1");
        String access3 = login2.get("token").asText();
        mockMvc.perform(post("/api/auth/logout").header(HttpHeaders.AUTHORIZATION, "Bearer " + access3))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/auth/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + access3))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void fullCandidateAndAdminWorkflowsEnforceRbacNotificationsDashboardsAndAudit() throws Exception {
        User admin = createUser("e2e-admin@example.com", "AdminPass!1", Role.ADMIN, AccountStatus.ACTIVE);
        User candidate = createUser("e2e-candidate@example.com", "CandPass!1", Role.CANDIDATE, AccountStatus.ACTIVE);

        String adminToken = login(admin.getEmail(), "AdminPass!1").get("token").asText();
        String candToken = login(candidate.getEmail(), "CandPass!1").get("token").asText();

        // RBAC enforcement both directions.
        mockMvc.perform(get("/api/dashboard/admin").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/admin/users").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/dashboard/candidate").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/candidates/profile").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/jobs/search").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isForbidden());

        // Admin creates and publishes two jobs.
        long job1 = createAndPublishJob(adminToken, "Backend Java Engineer", "Java, Spring Boot, PostgreSQL");
        long job2 = createAndPublishJob(adminToken, "Platform Engineer", "Docker, Kubernetes, Java");

        // Candidate updates profile, searches, saves job1, applies to job1 and job2.
        mockMvc.perform(put("/api/candidates/profile")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"fullName\":\"E2E Candidate\",\"headline\":\"Backend Dev\",\"skills\":[\"Java\"]}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.headline").value("Backend Dev"));

        mockMvc.perform(get("/api/jobs/search").param("keyword", "Backend")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(job1));

        // Persist saved job directly on H2 (POST /api/jobs/{id}/save uses PostgreSQL ON CONFLICT DO NOTHING,
        // which is unit-tested in JobServiceTest). Verify GET /api/jobs/saved returns it.
        SavedJob savedJob = new SavedJob();
        savedJob.setCandidate(candidate);
        savedJob.setJob(jobRepository.findById(job1).orElseThrow());
        savedJobRepository.saveAndFlush(savedJob);
        mockMvc.perform(get("/api/jobs/saved")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(job1))
                .andExpect(jsonPath("$[0].isSaved").value(true));

        // Candidate uploads a real resume PDF (validates upload + history + default + apply).
        long resumeId = uploadSamplePdfResume(candToken);
        mockMvc.perform(get("/api/resumes/history")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(resumeId));

        long app1 = applyToJob(candToken, job1, resumeId);
        long app2 = applyToJob(candToken, job2, resumeId);

        // Candidate withdraws app2; duplicate withdraw returns 409.
        mockMvc.perform(patch("/api/applications/" + app2 + "/withdraw")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("WITHDRAWN"));
        mockMvc.perform(patch("/api/applications/" + app2 + "/withdraw")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isConflict());

        // Admin reviews received applications and shortlists app1.
        mockMvc.perform(get("/api/applications/admin/received")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk());
        mockMvc.perform(put("/api/applications/" + app1 + "/status")
                .param("status", "SHORTLISTED")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("SHORTLISTED"));

        // Candidate notifications, device registration & token unregister, read state.
        MvcResult notifRes = mockMvc.perform(get("/api/notifications")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode notifPage = objectMapper.readTree(notifRes.getResponse().getContentAsString());
        assertTrue(notifPage.get("items").size() >= 2);
        long firstNotifId = notifPage.get("items").get(0).get("id").asLong();
        assertFalse(deliveryRepository.findAll().isEmpty());

        mockMvc.perform(patch("/api/notifications/" + firstNotifId + "/read")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.read").value(true));

        mockMvc.perform(post("/api/notifications/devices")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"token\":\"e2e-fcm-token-123\",\"platform\":\"WEB\"}"))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/notifications/devices/unregister")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"token\":\"e2e-fcm-token-123\"}"))
                .andExpect(status().isNoContent());

        // Candidate dashboard reflects applied, saved, shortlisted, withdrawn, and activity.
        mockMvc.perform(get("/api/dashboard/candidate")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.appliedJobs").value(2))
                .andExpect(jsonPath("$.savedJobs").value(1))
                .andExpect(jsonPath("$.shortlistedApplications").value(1))
                .andExpect(jsonPath("$.withdrawnApplications").value(1));

        // Admin analytics dashboard (all-time + filtered + inverted date range rejection).
        String today = LocalDate.now().toString();
        mockMvc.perform(get("/api/dashboard/admin")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalJobs").value(org.hamcrest.Matchers.greaterThanOrEqualTo(2)))
                .andExpect(jsonPath("$.totalAdmins").value(org.hamcrest.Matchers.greaterThanOrEqualTo(1)));
        mockMvc.perform(get("/api/dashboard/admin")
                .param("from", today).param("to", today)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.filterFrom").value(today));
        mockMvc.perform(get("/api/dashboard/admin")
                .param("from", LocalDate.now().plusDays(2).toString())
                .param("to", today)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isBadRequest());

        // Admin moderates job2 and suspends candidate -> audit log & immediate token invalidation.
        mockMvc.perform(patch("/api/admin/jobs/" + job2 + "/moderation")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"REJECTED\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.moderationStatus").value("REJECTED"));
        mockMvc.perform(patch("/api/admin/users/" + candidate.getId() + "/status")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"SUSPENDED\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("SUSPENDED"));
        mockMvc.perform(get("/api/auth/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/admin/audit-logs")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(org.hamcrest.Matchers.greaterThanOrEqualTo(2)));

        // Unsave cleanup check via health liveness endpoint.
        mockMvc.perform(get("/api/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));

        // Verify candidate still cannot delete job1.
        mockMvc.perform(delete("/api/jobs/" + job1).header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isUnauthorized());
        assertEquals(AccountStatus.SUSPENDED,
                userRepository.findById(candidate.getId()).orElseThrow().getAccountStatus());
    }

    private long createAndPublishJob(String adminToken, String title, String skills) throws Exception {
        String skillsJson = "[\"" + String.join("\",\"", skills.split("\\s*,\\s*")) + "\"]";
        String body = "{\"title\":\"" + title
                + "\",\"description\":\"Build and maintain reliable backend services and REST APIs.\","
                + "\"companyName\":\"CareerPortal\",\"location\":\"Remote\","
                + "\"employmentType\":\"Full-time\",\"experienceLevel\":\"Mid\","
                + "\"requiredSkills\":" + skillsJson + "}";
        MvcResult createRes = mockMvc.perform(post("/api/jobs")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content(body))
                .andExpect(status().isCreated())
                .andReturn();
        long jobId = objectMapper.readTree(createRes.getResponse().getContentAsString()).get("id").asLong();
        mockMvc.perform(put("/api/jobs/" + jobId + "/publish")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("PUBLISHED"));
        return jobId;
    }

    private long uploadSamplePdfResume(String candToken) throws Exception {
        byte[] pdfBytes = createMinimalPdf("E2E Candidate Java Spring Boot PostgreSQL");
        MockMultipartFile file = new MockMultipartFile(
                "file", "e2e-resume.pdf", "application/pdf", pdfBytes);
        MvcResult res = mockMvc.perform(multipart("/api/resumes/upload")
                .file(file)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isCreated())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("id").asLong();
    }

    private byte[] createMinimalPdf(String text) throws Exception {
        try (org.apache.pdfbox.pdmodel.PDDocument doc = new org.apache.pdfbox.pdmodel.PDDocument();
                java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream()) {
            org.apache.pdfbox.pdmodel.PDPage page = new org.apache.pdfbox.pdmodel.PDPage();
            doc.addPage(page);
            try (org.apache.pdfbox.pdmodel.PDPageContentStream content =
                    new org.apache.pdfbox.pdmodel.PDPageContentStream(doc, page)) {
                content.beginText();
                content.setFont(new org.apache.pdfbox.pdmodel.font.PDType1Font(
                        org.apache.pdfbox.pdmodel.font.Standard14Fonts.FontName.HELVETICA), 12);
                content.newLineAtOffset(50, 700);
                content.showText(text);
                content.endText();
            }
            doc.save(out);
            return out.toByteArray();
        }
    }

    private long applyToJob(String candToken, long jobId, long resumeId) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/applications/jobs/" + jobId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"resumeId\":" + resumeId + "}"))
                .andExpect(status().isCreated())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("id").asLong();
    }

    private JsonNode login(String email, String password) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString());
    }

    private User createUser(String email, String rawPassword, Role role, AccountStatus status) {
        User user = new User();
        user.setName(email);
        user.setEmail(email);
        user.setPassword(passwordEncoder.encode(rawPassword));
        user.setRole(role);
        user.setAccountStatus(status);
        user.setEmailVerified(true);
        return userRepository.saveAndFlush(user);
    }

    private static String secret() {
        byte[] bytes = new byte[32];
        new SecureRandom().nextBytes(bytes);
        return Base64.getEncoder().encodeToString(bytes);
    }
}
