package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.AIResumeAnalysisRequest;
import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class AIAnalysisHistoryServiceTest {

    private AIProviderSelectionService providerSelectionService;
    private AIResumeAnalysisRepository analysisRepository;
    private UserRepository userRepository;
    private ResumeRepository resumeRepository;
    private AIAnalysisPdfService pdfService;
    private AIAnalysisHistoryService service;

    @BeforeEach
    void setUp() {
        providerSelectionService = mock(AIProviderSelectionService.class);
        analysisRepository = mock(AIResumeAnalysisRepository.class);
        userRepository = mock(UserRepository.class);
        resumeRepository = mock(ResumeRepository.class);
        pdfService = mock(AIAnalysisPdfService.class);
        service = new AIAnalysisHistoryService(
                providerSelectionService,
                analysisRepository,
                userRepository,
                resumeRepository,
                pdfService,
                new ObjectMapper());
    }

    @Test
    void analyzeResumePersistsNormalizedResultForAuthenticatedOwner()
            throws Exception {
        User user = mock(User.class);
        when(user.getId()).thenReturn(7L);
        Resume resume = mock(Resume.class);
        when(resume.getId()).thenReturn(42L);
        when(resume.getOriginalFileName()).thenReturn("resume.pdf");
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        when(resumeRepository.findByIdAndUserId(42L, 7L))
                .thenReturn(Optional.of(resume));

        AIResumeAnalysisRequest request = new AIResumeAnalysisRequest();
        request.setProvider("OPENAI");
        request.setApiKeyId(9L);
        request.setModel("gpt-model");
        request.setResumeId(42L);
        request.setAnalysisType("COMPLETE");

        String result = """
                {
                  "atsScore": 82,
                  "scoreExplanation": "Strong skills alignment.",
                  "strengths": ["Relevant experience"],
                  "weaknesses": ["Short summary"],
                  "missingSkills": ["Kubernetes"],
                  "suggestions": ["Add project outcomes."],
                  "summary": "A strong resume."
                }
                """;
        when(providerSelectionService.analyzeResume(
                "candidate@example.com", request))
                .thenReturn(new AIAnalysisResponse("OPENAI", "gpt-model", result));
        when(analysisRepository.save(any(AIResumeAnalysisRecord.class)))
                .thenAnswer(invocation -> {
                    AIResumeAnalysisRecord saved = invocation.getArgument(0);
                    ReflectionTestUtils.setField(saved, "id", 100L);
                    return saved;
                });

        var response = service.analyzeResume(
                "candidate@example.com", request);

        assertEquals(100L, response.id());
        assertEquals(42L, response.resumeId());
        assertEquals("resume.pdf", response.resumeFileName());
        assertEquals("OPENAI", response.provider());
        assertEquals("gpt-model", response.model());
        assertEquals(82, new ObjectMapper()
                .readTree(response.result()).path("atsScore").asInt());
        verify(resumeRepository).findByIdAndUserId(42L, 7L);
        verify(analysisRepository).save(any(AIResumeAnalysisRecord.class));
    }

    @Test
    void rejectsAnalysisThatDoesNotBelongToAuthenticatedUser() {
        User user = mock(User.class);
        when(user.getId()).thenReturn(7L);
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        when(analysisRepository.findByIdAndUser_Id(100L, 7L))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getAnalysis("candidate@example.com", 100L));

        assertEquals(404, exception.getStatusCode().value());
        verify(analysisRepository).findByIdAndUser_Id(100L, 7L);
    }

    @Test
    void buildsPdfFromStoredAnalysisWithoutCallingProvider() throws Exception {
        User user = mock(User.class);
        when(user.getId()).thenReturn(7L);
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        AIResumeAnalysisRecord record = new AIResumeAnalysisRecord();
        record.setResumeId(42L);
        record.setResumeFileName("resume.pdf");
        record.setProvider("GEMINI");
        record.setModel("gemini-model");
        record.setResult("{\"atsScore\":80}");
        when(analysisRepository.findByIdAndUser_Id(100L, 7L))
                .thenReturn(Optional.of(record));
        byte[] expectedPdf = {37, 80, 68, 70};
        when(pdfService.generatePdf(any(AIAnalysisResponse.class)))
                .thenReturn(expectedPdf);

        assertArrayEquals(
                expectedPdf,
                service.downloadPdf("candidate@example.com", 100L));
        verify(pdfService).generatePdf(any(AIAnalysisResponse.class));
        verifyNoInteractions(providerSelectionService);
    }

    @Test
    void rejectsInvalidProviderOutputInsteadOfSavingUnusableHistory() {
        User user = mock(User.class);
        when(user.getId()).thenReturn(7L);
        Resume resume = mock(Resume.class);
        when(resume.getId()).thenReturn(42L);
        when(resume.getOriginalFileName()).thenReturn("resume.docx");
        when(userRepository.findByEmail("candidate@example.com"))
                .thenReturn(Optional.of(user));
        when(resumeRepository.findByIdAndUserId(42L, 7L))
                .thenReturn(Optional.of(resume));

        AIResumeAnalysisRequest request = new AIResumeAnalysisRequest();
        request.setResumeId(42L);
        when(providerSelectionService.analyzeResume(
                "candidate@example.com", request))
                .thenReturn(new AIAnalysisResponse(
                        "GEMINI", "model", "not-json"));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.analyzeResume("candidate@example.com", request));

        assertEquals(502, exception.getStatusCode().value());
    }
}
