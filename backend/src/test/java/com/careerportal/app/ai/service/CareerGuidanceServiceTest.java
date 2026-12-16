package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.CareerGuidanceResponse;
import com.careerportal.app.ai.dto.GenerateCareerGuidanceRequest;
import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.CandidateProfileDetailsResponse;
import com.careerportal.app.service.CandidateProfileService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class CareerGuidanceServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private CandidateProfileService candidateProfileService;
    private AIProviderSelectionService providerSelectionService;
    private CareerGuidanceService service;

    @BeforeEach
    void setUp() {
        candidateProfileService = mock(CandidateProfileService.class);
        providerSelectionService = mock(AIProviderSelectionService.class);
        service = new CareerGuidanceService(
                candidateProfileService,
                providerSelectionService,
                new ObjectMapper());
    }

    @Test
    void generatesStructuredGuidanceUsingAuthenticatedCandidateProfile() {
        when(candidateProfileService.getMyCandidateProfile(EMAIL))
                .thenReturn(candidateProfile());
        when(providerSelectionService.generateAnalysis(
                eq(EMAIL), eq("GEMINI"), eq(14L), eq("gemini-2.5-flash"),
                anyString()))
                .thenReturn(new AIAnalysisResponse(
                        "GEMINI",
                        "gemini-2.5-flash",
                        validGuidanceJson()));

        CareerGuidanceResponse response = service.generateGuidance(
                EMAIL, request());

        assertEquals("Platform Engineer", response.targetRole());
        assertEquals(1, response.careerPaths().size());
        assertEquals(87.0, response.careerPaths().get(0).fitScore(), 0.001);
        assertEquals("Kubernetes", response.skillGaps().get(0).skill());
        assertEquals(List.of("Cloud architecture", "Kubernetes"),
                response.recommendedSkills());
        assertEquals("Build a deployment pipeline",
                response.learningRoadmap().get(0).actions().get(0));
        verify(candidateProfileService).getMyCandidateProfile(EMAIL);
        verify(providerSelectionService).generateAnalysis(
                eq(EMAIL), eq("GEMINI"), eq(14L), eq("gemini-2.5-flash"),
                anyString());
    }

    @Test
    void rejectsProfileWithoutCareerContextBeforeCallingProvider() {
        when(candidateProfileService.getMyCandidateProfile(EMAIL))
                .thenReturn(emptyProfile());
        GenerateCareerGuidanceRequest request = request();
        request.setTargetRole(null);

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.generateGuidance(EMAIL, request));

        assertEquals(HttpStatus.BAD_REQUEST, exception.getStatusCode());
        verifyNoInteractions(providerSelectionService);
    }

    @Test
    void rejectsMalformedProviderResultAsBadGateway() {
        when(candidateProfileService.getMyCandidateProfile(EMAIL))
                .thenReturn(candidateProfile());
        when(providerSelectionService.generateAnalysis(
                eq(EMAIL), eq("GEMINI"), eq(14L), eq("gemini-2.5-flash"),
                anyString()))
                .thenReturn(new AIAnalysisResponse(
                        "GEMINI", "gemini-2.5-flash", "{\"careerPaths\": []}"));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.generateGuidance(EMAIL, request()));

        assertEquals(HttpStatus.BAD_GATEWAY, exception.getStatusCode());
    }

    private GenerateCareerGuidanceRequest request() {
        GenerateCareerGuidanceRequest request =
                new GenerateCareerGuidanceRequest();
        request.setProvider("GEMINI");
        request.setApiKeyId(14L);
        request.setModel("gemini-2.5-flash");
        request.setTargetRole("Platform Engineer");
        return request;
    }

    private CandidateProfileDetailsResponse candidateProfile() {
        return new CandidateProfileDetailsResponse(
                7L,
                "Candidate",
                EMAIL,
                "CANDIDATE",
                null,
                "Backend engineer",
                null,
                null,
                new CandidateProfileData.JobPreferences(
                        List.of("Platform Engineer"),
                        List.of(),
                        List.of(),
                        false,
                        null),
                List.of("Java", "Spring Boot"),
                List.of(new CandidateProfileData.Experience(
                        "Backend Developer",
                        "Example Company",
                        "2022-2025",
                        "Built Spring services and APIs.")),
                List.of(new CandidateProfileData.Education(
                        "Computer Science",
                        "Example University",
                        "2018-2022",
                        null)),
                null);
    }

    private CandidateProfileDetailsResponse emptyProfile() {
        return new CandidateProfileDetailsResponse(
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
                null);
    }

    private String validGuidanceJson() {
        return """
                {
                  "summary": "Build on your backend experience and add cloud skills.",
                  "careerPaths": [
                    {
                      "title": "Platform Engineer",
                      "description": "A reasonable progression from backend engineering.",
                      "fitScore": 87,
                      "nextSteps": ["Build a cloud deployment project."]
                    }
                  ],
                  "skillGaps": [
                    {
                      "skill": "Kubernetes",
                      "currentLevel": "Not listed",
                      "targetLevel": "Intermediate",
                      "rationale": "Platform roles commonly use container orchestration.",
                      "recommendation": "Deploy a small service to a local cluster."
                    }
                  ],
                  "recommendedSkills": ["Cloud architecture", "Kubernetes"],
                  "learningRoadmap": [
                    {
                      "title": "Cloud foundations",
                      "duration": "4 weeks",
                      "objective": "Deploy and monitor a small service.",
                      "skills": ["Cloud architecture"],
                      "actions": ["Build a deployment pipeline"]
                    }
                  ]
                }
                """;
    }
}
