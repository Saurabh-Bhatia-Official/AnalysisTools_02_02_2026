package com.careerportal.app.controller;

import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.ResumeParsingService;
import com.careerportal.app.service.ResumeService;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ResumeController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class ResumeControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String AUTH_HEADER = "Authorization";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ResumeService resumeService;

    @MockitoBean
    private ResumeParsingService resumeParsingService;

    @MockitoBean
    private UserRepository userRepository;

    @MockitoBean
    private PasswordEncoder passwordEncoder;

    @MockitoBean
    private JwtService jwtService;

    @TempDir
    private Path tempDir;

    @BeforeEach
    void authenticateCandidate() {
        when(jwtService.extractUsername("valid-token")).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL))
                .thenReturn(Optional.of(candidateUser()));
        when(jwtService.isTokenValid(eq("valid-token"), any(UserDetails.class), anyInt()))
                .thenReturn(true);
    }

    @Test
    void uploadReturnsTheResumeDocumentContract() throws Exception {
        when(resumeService.uploadResume(eq(7L), any()))
                .thenReturn(resume(tempDir.resolve("resume.pdf").toString()));

        mockMvc.perform(multipart("/api/resumes/upload")
                        .file(pdfFile())
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(41))
                .andExpect(jsonPath("$.fileName").value("candidate.pdf"))
                .andExpect(jsonPath("$.fileSizeBytes").value(4))
                .andExpect(jsonPath("$.fileType").value("pdf"))
                .andExpect(jsonPath("$.storedFileName").doesNotExist())
                .andExpect(jsonPath("$.filePath").doesNotExist());
    }

    @Test
    void historyUsesTheSameResumeDocumentContract() throws Exception {
        when(resumeService.getResumeHistory(7L))
                .thenReturn(List.of(resume(tempDir.resolve("resume.pdf").toString())));

        mockMvc.perform(get("/api/resumes/history")
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(41))
                .andExpect(jsonPath("$[0].fileName").value("candidate.pdf"))
                .andExpect(jsonPath("$[0].fileSizeBytes").value(4))
                .andExpect(jsonPath("$[0].fileType").value("pdf"));
    }

    @Test
    void replaceReturnsTheUpdatedResumeDocument() throws Exception {
        when(resumeService.replaceResume(eq(41L), eq(7L), any()))
                .thenReturn(resume(tempDir.resolve("replacement.pdf").toString()));

        mockMvc.perform(multipart("/api/resumes/41/replace")
                        .file(pdfFile())
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(41))
                .andExpect(jsonPath("$.fileName").value("candidate.pdf"))
                .andExpect(jsonPath("$.fileSizeBytes").value(4));
    }

    @Test
    void downloadUsesTheOriginalFileNameAndReturnsBinaryContent() throws Exception {
        byte[] fileBytes = new byte[] {1, 2, 3, 4};
        Path filePath = tempDir.resolve("stored-resume.pdf");
        Files.write(filePath, fileBytes);
        when(resumeService.getResume(41L, 7L))
                .thenReturn(resume(filePath.toString()));

        mockMvc.perform(get("/api/resumes/41/download")
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(header().string(
                        "Content-Disposition",
                        org.hamcrest.Matchers.containsString("candidate.pdf")))
                .andExpect(content().bytes(fileBytes));
    }

    @Test
    void deleteRemainsAvailableForTheOwnedResume() throws Exception {
        mockMvc.perform(delete("/api/resumes/41")
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.message").value("Resume deleted successfully."));
    }

    private MockMultipartFile pdfFile() {
        return new MockMultipartFile(
                "file",
                "candidate.pdf",
                MediaType.APPLICATION_PDF_VALUE,
                new byte[] {1, 2, 3, 4});
    }

    private Resume resume(String filePath) {
        Resume resume = new Resume();
        ReflectionTestUtils.setField(resume, "id", 41L);
        ReflectionTestUtils.setField(
                resume, "uploadedAt", LocalDateTime.parse("2026-03-08T10:00:00"));
        resume.setOriginalFileName("candidate.pdf");
        resume.setStoredFileName("stored-resume.pdf");
        resume.setFilePath(filePath);
        resume.setFileSize(4L);
        resume.setContentType(MediaType.APPLICATION_PDF_VALUE);
        resume.setUser(candidateUser());
        return resume;
    }

    private User candidateUser() {
        User user = new User();
        user.setId(7L);
        user.setName("Alex Candidate");
        user.setEmail(EMAIL);
        user.setPassword("encoded-password");
        user.setRole(Role.CANDIDATE);
        return user;
    }
}
