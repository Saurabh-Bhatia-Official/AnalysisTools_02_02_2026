package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.EvaluateInterviewAnswerRequest;
import com.careerportal.app.ai.dto.GenerateInterviewRequest;
import com.careerportal.app.ai.model.InterviewEvaluation;
import com.careerportal.app.ai.repository.InterviewEvaluationRepository;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeParsingService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class InterviewPreparationServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private static final Long CANDIDATE_ID = 7L;

    private AIProviderSelectionService providerSelectionService;
    private ResumeParsingService resumeParsingService;
    private JobRepository jobRepository;
    private UserRepository userRepository;
    private InterviewEvaluationRepository evaluationRepository;
    private InterviewPreparationService service;

    @BeforeEach
    void setUp() {
        providerSelectionService = mock(AIProviderSelectionService.class);
        resumeParsingService = mock(ResumeParsingService.class);
        jobRepository = mock(JobRepository.class);
        userRepository = mock(UserRepository.class);
        evaluationRepository = mock(InterviewEvaluationRepository.class);
        service = new InterviewPreparationService(
                providerSelectionService,
                resumeParsingService,
                jobRepository,
                userRepository,
                evaluationRepository,
                new ObjectMapper());
    }

    @Test
    void generatesStructuredQuestionsFromOwnedResumeAndPublishedJob()
            throws Exception {
        User candidate = candidate();
        Job job = publishedJob();
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(jobRepository.findById(12L)).thenReturn(Optional.of(job));
        when(resumeParsingService.extractResumeText(9L, CANDIDATE_ID))
                .thenReturn("Java, Spring Boot, and PostgreSQL experience.");
        when(providerSelectionService.generateAnalysis(
                eq(EMAIL), eq("GEMINI"), eq(4L), eq("gemini-2.5-flash"), anyString()))
                .thenReturn(new AIAnalysisResponse(
                        "GEMINI",
                        "gemini-2.5-flash",
                        """
                                {
                                  "questions": [
                                    {
                                      "question": "How do you manage Spring transactions?",
                                      "category": "TECHNICAL",
                                      "keyPoints": ["Propagation", "Rollback"],
                                      "sampleApproach": "Explain a production example."
                                    }
                                  ]
                                }
                                """));

        var response = service.generateQuestions(EMAIL, generationRequest());

        assertEquals("TECHNICAL", response.interviewType());
        assertEquals("Backend Engineer", response.jobTitle());
        assertEquals("GEMINI", response.provider());
        assertEquals(1, response.questions().size());
        assertEquals("TECHNICAL", response.questions().get(0).category());
        assertEquals(
                List.of("Propagation", "Rollback"),
                response.questions().get(0).keyPoints());
        verify(resumeParsingService).extractResumeText(9L, CANDIDATE_ID);
        verifyNoInteractions(evaluationRepository);
    }

    @Test
    void evaluatesAnswerAndReturnsPersistedOwnerScopedHistory() {
        User candidate = candidate();
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(providerSelectionService.generateAnalysis(
                eq(EMAIL), eq("OPENAI"), eq(5L), eq("gpt-test"), anyString()))
                .thenReturn(new AIAnalysisResponse(
                        "OPENAI",
                        "gpt-test",
                        """
                                {
                                  "clarityScore": 82,
                                  "relevanceScore": 91,
                                  "feedback": "The example is relevant and clear.",
                                  "suggestions": ["State the measurable outcome."]
                                }
                                """));
        when(evaluationRepository.save(any(InterviewEvaluation.class)))
                .thenAnswer(invocation -> {
                    InterviewEvaluation saved = invocation.getArgument(0);
                    ReflectionTestUtils.setField(saved, "id", 31L);
                    saved.onCreate();
                    return saved;
                });
        EvaluateInterviewAnswerRequest request = new EvaluateInterviewAnswerRequest();
        request.setProvider("OPENAI");
        request.setApiKeyId(5L);
        request.setModel("gpt-test");
        request.setQuestion("Describe a time you improved a system.");
        request.setCandidateAnswer(
                "I identified the slow query and improved it with an index.");
        request.setTargetRole("Backend Engineer");

        var evaluated = service.evaluateAnswer(EMAIL, request);
        var historyRecord = historyRecord(candidate);
        when(evaluationRepository.findAllByUser_IdOrderBySubmittedAtDesc(
                CANDIDATE_ID)).thenReturn(List.of(historyRecord));

        var history = service.getHistory(EMAIL);

        assertEquals(31L, evaluated.id());
        assertEquals(82, evaluated.clarityScore());
        assertEquals(List.of("State the measurable outcome."), evaluated.suggestions());
        assertEquals(1, history.size());
        assertEquals(31L, history.get(0).id());
        verify(evaluationRepository)
                .findAllByUser_IdOrderBySubmittedAtDesc(CANDIDATE_ID);
    }

    @Test
    void rejectsNonCandidateWithoutCallingAiProvider() {
        User employer = candidate();
        employer.setRole(Role.ADMIN);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(employer));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.generateQuestions(EMAIL, generationRequest()));

        assertEquals(403, exception.getStatusCode().value());
        verifyNoInteractions(providerSelectionService, jobRepository);
    }

    private User candidate() {
        User candidate = new User();
        candidate.setId(CANDIDATE_ID);
        candidate.setEmail(EMAIL);
        candidate.setRole(Role.CANDIDATE);
        return candidate;
    }

    private Job publishedJob() {
        Job job = new Job();
        job.setId(12L);
        job.setTitle("Backend Engineer");
        job.setDescription("Build backend services.");
        job.setRequiredSkills("Java, Spring Boot");
        job.setStatus(JobStatus.PUBLISHED);
        return job;
    }

    private GenerateInterviewRequest generationRequest() {
        GenerateInterviewRequest request = new GenerateInterviewRequest();
        request.setProvider("GEMINI");
        request.setApiKeyId(4L);
        request.setModel("gemini-2.5-flash");
        request.setResumeId(9L);
        request.setJobId(12L);
        request.setInterviewType("TECHNICAL");
        request.setNumberOfQuestions(1);
        return request;
    }

    private InterviewEvaluation historyRecord(User candidate) {
        InterviewEvaluation record = new InterviewEvaluation();
        record.setUser(candidate);
        record.setProvider("OPENAI");
        record.setModel("gpt-test");
        record.setQuestion("Describe a time you improved a system.");
        record.setCandidateAnswer("I identified the slow query and improved it with an index.");
        record.setClarityScore(82);
        record.setRelevanceScore(91);
        record.setFeedback("The example is relevant and clear.");
        record.setSuggestionsJson("[\"State the measurable outcome.\"]");
        record.onCreate();
        ReflectionTestUtils.setField(record, "id", 31L);
        ReflectionTestUtils.setField(
                record, "submittedAt", LocalDateTime.of(2026, 12, 16, 10, 0));
        return record;
    }
}
