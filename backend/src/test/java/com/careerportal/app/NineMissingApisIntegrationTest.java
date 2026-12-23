package com.careerportal.app;

import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.ByteArrayOutputStream;
import java.security.SecureRandom;
import java.util.Base64;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.Standard14Fonts;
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

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class NineMissingApisIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private UserRepository userRepository;
    @Autowired private PasswordEncoder passwordEncoder;

    private static final String TEST_JWT_SECRET = secret();
    private static final String TEST_ENCRYPTION_SECRET = secret();

    @DynamicPropertySource
    static void configure(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url",
                () -> "jdbc:h2:mem:careerportal_nine;DB_CLOSE_DELAY=-1");
        registry.add("spring.datasource.driver-class-name", () -> "org.h2.Driver");
        registry.add("spring.datasource.username", () -> "sa");
        registry.add("spring.datasource.password", () -> "test-only");
        registry.add("jwt.secret", () -> TEST_JWT_SECRET);
        registry.add("app.encryption.secret", () -> TEST_ENCRYPTION_SECRET);
        registry.add("app.notifications.dispatch-delay-ms", () -> "3600000");
    }

    @Test
    void endorsesPreferencesRecruiterProfileAndDispatchStatusWorkEndToEnd() throws Exception {
        User admin = createUser("nine-admin@example.com", "AdminPass!1", Role.ADMIN);
        User candidate = createUser("nine-cand@example.com", "CandPass!1", Role.CANDIDATE);
        User peer = createUser("nine-peer@example.com", "PeerPass!1", Role.CANDIDATE);

        String adminToken = login(admin.getEmail(), "AdminPass!1");
        String candToken = login(candidate.getEmail(), "CandPass!1");
        String peerToken = login(peer.getEmail(), "PeerPass!1");

        // 1. Recruiter profile (ADMIN manages, CANDIDATE forbidden, public hides email/phone).
        mockMvc.perform(get("/api/recruiter/profile").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isForbidden());
        mockMvc.perform(put("/api/recruiter/profile")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"fullName\":\"Lead Recruiter\",\"companyName\":\"Acme Corp\",\"title\":\"Hiring Lead\",\"phone\":\"555-0100\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.companyName").value("Acme Corp"))
                .andExpect(jsonPath("$.email").value(admin.getEmail()));
        mockMvc.perform(get("/api/recruiter/" + admin.getId() + "/profile")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.companyName").value("Acme Corp"))
                .andExpect(jsonPath("$.email").value(nullValue()))
                .andExpect(jsonPath("$.phone").value(nullValue()));

        // 2. Endorsements (peer endorses candidate, self-endorse rejected, candidate reads & deletes).
        mockMvc.perform(post("/api/endorsements")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"candidateId\":" + candidate.getId() + ",\"skill\":\"Java\",\"comment\":\"Self\"}"))
                .andExpect(status().isBadRequest());

        MvcResult endorsed = mockMvc.perform(post("/api/endorsements")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + peerToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"candidateId\":" + candidate.getId() + ",\"skill\":\"Spring Boot\",\"relationship\":\"Teammate\",\"comment\":\"Strong backend engineer.\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.skill").value("Spring Boot"))
                .andReturn();
        long endorsementId = objectMapper.readTree(endorsed.getResponse().getContentAsString()).get("id").asLong();

        mockMvc.perform(get("/api/endorsements/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(endorsementId));

        // 3. Server-persisted privacy preferences block further endorsements when disabled.
        mockMvc.perform(put("/api/preferences")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"profilePublic\":false,\"showEmail\":false,\"allowEndorsements\":false,\"emailAlerts\":false,\"jobMatchAlerts\":true,\"weeklyDigest\":true,\"pushEnabled\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.allowEndorsements").value(false))
                .andExpect(jsonPath("$.pushEnabled").value(false));
        mockMvc.perform(get("/api/preferences").header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.weeklyDigest").value(true));
        mockMvc.perform(post("/api/endorsements")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + peerToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"candidateId\":" + candidate.getId() + ",\"skill\":\"SQL\",\"comment\":\"Blocked\"}"))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/endorsements/" + endorsementId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isNoContent());

        // 4. Dispatch status endpoint returns safe booleans only.
        MvcResult statusRes = mockMvc.perform(get("/api/notifications/dispatch-status")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.emailConfigured").exists())
                .andExpect(jsonPath("$.pushConfigured").exists())
                .andReturn();
        String statusJson = statusRes.getResponse().getContentAsString();
        assertFalse(statusJson.toLowerCase().contains("password"));
        assertFalse(statusJson.toLowerCase().contains("secret"));

        // 8. Recruiter & company counts on admin analytics.
        createJob(adminToken, "Senior Java Engineer", "Acme Corp");
        createJob(adminToken, "Staff Backend Engineer", "acme corp");
        createJob(adminToken, "Data Engineer", "Beta Labs");
        mockMvc.perform(get("/api/dashboard/admin").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalRecruiters").value(greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.totalCompanies").value(greaterThanOrEqualTo(2)));

        // 9. AI model discovery endpoint (no secrets exposed).
        MvcResult modelsRes = mockMvc.perform(get("/api/ai/models")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode models = objectMapper.readTree(modelsRes.getResponse().getContentAsString());
        assertEquals(5, models.size());
        assertFalse(modelsRes.getResponse().getContentAsString().contains("encrypted"));

        mockMvc.perform(get("/api/ai/models").param("provider", "GEMINI")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + candToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].provider").value("GEMINI"));
    }

    @Test
    void resumePreviewImmutablePinsAndDefaultSelectionWorkEndToEnd() throws Exception {
        User owner = createUser("nine-resume-owner@example.com", "OwnerPass!1", Role.CANDIDATE);
        User other = createUser("nine-resume-other@example.com", "OtherPass!1", Role.CANDIDATE);
        String ownerToken = login(owner.getEmail(), "OwnerPass!1");
        String otherToken = login(other.getEmail(), "OtherPass!1");

        long v1 = uploadPdf(ownerToken, "cv-v1.pdf", "Alice Java Spring Boot Developer");
        // 5. Text preview works for owner and rejects other candidate.
        mockMvc.perform(get("/api/resumes/" + v1 + "/preview")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.text").value(containsString("Spring Boot")))
                .andExpect(jsonPath("$.fileType").value("pdf"))
                .andExpect(jsonPath("$.versionNumber").value(1));
        mockMvc.perform(get("/api/resumes/" + v1 + "/preview")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + otherToken))
                .andExpect(status().isNotFound());

        // 6. Pin v1 -> replace creates v2 without overwriting v1 -> deleting pinned v1 returns 409.
        mockMvc.perform(post("/api/resumes/" + v1 + "/pin")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"label\":\"Submitted to Acme\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.versionNumber").value(1))
                .andExpect(jsonPath("$.label").value("Submitted to Acme"));

        long v2 = replacePdf(ownerToken, v1, "cv-v2.pdf", "Alice Updated Kubernetes Architect");
        assertTrue(v2 != v1);

        mockMvc.perform(get("/api/resumes/" + v1 + "/preview")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.text").value(containsString("Spring Boot")));
        mockMvc.perform(get("/api/resumes/" + v1 + "/versions")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));
        mockMvc.perform(get("/api/resumes/pins")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].resumeId").value(v1));
        mockMvc.perform(delete("/api/resumes/" + v1)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isConflict());

        // 7. Server-managed default selection via GET/PUT /api/resumes/default.
        mockMvc.perform(put("/api/resumes/default")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"resumeId\":" + v1 + "}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(v1))
                .andExpect(jsonPath("$.defaultResume").value(true));
        mockMvc.perform(get("/api/resumes/default")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + ownerToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(v1));
    }

    private void createJob(String adminToken, String title, String company) throws Exception {
        String body = "{\"title\":\"" + title
                + "\",\"description\":\"Build and maintain production backend services and APIs.\","
                + "\"companyName\":\"" + company + "\",\"location\":\"Remote\","
                + "\"employmentType\":\"Full-time\",\"requiredSkills\":[\"Java\"]}";
        mockMvc.perform(post("/api/jobs")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                .contentType(MediaType.APPLICATION_JSON)
                .content(body))
                .andExpect(status().isCreated());
    }

    private long uploadPdf(String token, String filename, String text) throws Exception {
        MockMultipartFile file = new MockMultipartFile("file", filename, "application/pdf", pdf(text));
        MvcResult res = mockMvc.perform(multipart("/api/resumes/upload").file(file)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isCreated())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("id").asLong();
    }

    private long replacePdf(String token, long resumeId, String filename, String text) throws Exception {
        MockMultipartFile file = new MockMultipartFile("file", filename, "application/pdf", pdf(text));
        MvcResult res = mockMvc.perform(multipart("/api/resumes/" + resumeId + "/replace").file(file)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("id").asLong();
    }

    private byte[] pdf(String text) throws Exception {
        try (PDDocument doc = new PDDocument(); ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            PDPage page = new PDPage();
            doc.addPage(page);
            try (PDPageContentStream content = new PDPageContentStream(doc, page)) {
                content.beginText();
                content.setFont(new PDType1Font(Standard14Fonts.FontName.HELVETICA), 12);
                content.newLineAtOffset(50, 700);
                content.showText(text);
                content.endText();
            }
            doc.save(out);
            return out.toByteArray();
        }
    }

    private String login(String email, String password) throws Exception {
        MvcResult res = mockMvc.perform(post("/api/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(res.getResponse().getContentAsString()).get("token").asText();
    }

    private User createUser(String email, String rawPassword, Role role) {
        User user = new User();
        user.setName(email);
        user.setEmail(email);
        user.setPassword(passwordEncoder.encode(rawPassword));
        user.setRole(role);
        user.setAccountStatus(AccountStatus.ACTIVE);
        user.setEmailVerified(true);
        return userRepository.saveAndFlush(user);
    }

    private static String secret() {
        byte[] bytes = new byte[32];
        new SecureRandom().nextBytes(bytes);
        return Base64.getEncoder().encodeToString(bytes);
    }
}
