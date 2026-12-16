package com.careerportal.app.service;

import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.model.InterviewEvaluation;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.ai.repository.InterviewEvaluationRepository;
import com.careerportal.app.dto.ApplicationResponse;
import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.ProgressSnapshotResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.CandidateProfileDetails;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.CandidateProfileDetailsRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ProgressTrackingServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private static final LocalDateTime EVENT_TIME =
            LocalDateTime.parse("2026-12-02T10:00:00");

    @Mock
    private UserRepository userRepository;
    @Mock
    private ResumeRepository resumeRepository;
    @Mock
    private ApplicationRepository applicationRepository;
    @Mock
    private CandidateProfileDetailsRepository profileDetailsRepository;
    @Mock
    private AIResumeAnalysisRepository analysisRepository;
    @Mock
    private InterviewEvaluationRepository interviewEvaluationRepository;
    @Mock
    private JobMatchService jobMatchService;

    private ObjectMapper objectMapper;
    private ProgressTrackingService service;
    private User candidate;
    private Application application;

    @BeforeEach
    void setUp() throws Exception {
        objectMapper = new ObjectMapper();
        service = new ProgressTrackingService(
                userRepository,
                resumeRepository,
                applicationRepository,
                profileDetailsRepository,
                analysisRepository,
                interviewEvaluationRepository,
                jobMatchService,
                objectMapper);
        candidate = new User();
        candidate.setId(8L);
        candidate.setName("Alex Candidate");
        candidate.setEmail(EMAIL);
        candidate.setRole(Role.CANDIDATE);

        Job job = new Job();
        job.setId(19L);
        job.setTitle("Backend Engineer");
        job.setCompanyName("Example Inc");
        application = new Application();
        ReflectionTestUtils.setField(application, "id", 21L);
        ReflectionTestUtils.setField(application, "appliedAt", EVENT_TIME);
        application.setCandidate(candidate);
        application.setJob(job);
        application.setStatus(ApplicationStatus.SHORTLISTED);
    }

    @Test
    void returnsOwnedAnalysisApplicationMatchHistoryAndMilestones()
            throws Exception {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));

        AIResumeAnalysisRecord analysis = new AIResumeAnalysisRecord();
        ReflectionTestUtils.setField(analysis, "id", 12L);
        ReflectionTestUtils.setField(analysis, "analyzedAt", EVENT_TIME);
        analysis.setResumeFileName("resume.pdf");
        analysis.setResult("{\"atsScore\":86.5}");
        when(analysisRepository.findAllByUser_IdOrderByAnalyzedAtDesc(8L))
                .thenReturn(List.of(analysis));
        when(interviewEvaluationRepository
                .findAllByUser_IdOrderBySubmittedAtDesc(8L))
                .thenReturn(List.of(interviewEvaluation(candidate, EVENT_TIME, 31L)));
        when(applicationRepository.findByCandidateId(8L))
                .thenReturn(List.of(application));
        when(resumeRepository.findByUserIdOrderByUploadedAtDesc(8L))
                .thenReturn(List.of(new Resume()));
        CandidateProfileDetails profileDetails = new CandidateProfileDetails();
        profileDetails.setProfileData(objectMapper.writeValueAsString(
                new CandidateProfileData(
                        null,
                        "Backend Developer",
                        null,
                        "Remote",
                        new CandidateProfileData.JobPreferences(
                                List.of("Backend Engineer"),
                                List.of(),
                                List.of(),
                                false,
                                null),
                        List.of("Java"),
                        List.of(),
                        List.of())));
        when(profileDetailsRepository.findByUserId(8L))
                .thenReturn(Optional.of(profileDetails));
        JobResponse jobResponse = new JobResponse(
                19L,
                "Backend Engineer",
                "Example Inc",
                "Remote",
                "FULL_TIME",
                "Remote",
                null,
                null,
                null,
                "Build APIs",
                List.of("Java"),
                List.of("Java"),
                List.of(),
                100,
                EVENT_TIME,
                false,
                true,
                "SHORTLISTED",
                "PUBLISHED",
                null);
        when(jobMatchService.toCandidateApplication(application))
                .thenReturn(new ApplicationResponse(
                        21L,
                        "SHORTLISTED",
                        EVENT_TIME,
                        31L,
                        jobResponse));

        ProgressSnapshotResponse response = service.getProgress(EMAIL);

        assertEquals(12L, response.analysisHistory().get(0).id());
        assertEquals(86.5, response.analysisHistory().get(0).atsScore());
        assertEquals(21L, response.applicationHistory().get(0).id());
        assertEquals("SHORTLISTED", response.applicationHistory().get(0).status());
        assertEquals(100, response.jobMatchingHistory().get(0).matchPercentage());
        assertEquals("Dec 2026", response.monthlyMetrics().get(0).monthLabel());
        assertEquals(86.5, response.monthlyMetrics().get(0).averageAtsScore());
        assertEquals(1, response.monthlyMetrics().get(0).applicationsCount());
        assertEquals(1, response.monthlyMetrics().get(0).interviewsCount());
        assertEquals(4.0 / 6.0, response.careerMilestones().get(0).progress());
        assertEquals(1, response.careerMilestones().get(1).progress());
        assertEquals(1, response.careerMilestones().get(4).progress());
        verify(analysisRepository).findAllByUser_IdOrderByAnalyzedAtDesc(8L);
        verify(interviewEvaluationRepository)
                .findAllByUser_IdOrderBySubmittedAtDesc(8L);
        verify(applicationRepository).findByCandidateId(8L);
        verify(resumeRepository).findByUserIdOrderByUploadedAtDesc(8L);
        verify(profileDetailsRepository).findByUserId(8L);
    }

    @Test
    void assignsInterviewEvaluationsToTheirCandidateOwnedCalendarMonths()
            throws Exception {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(analysisRepository.findAllByUser_IdOrderByAnalyzedAtDesc(8L))
                .thenReturn(List.of());
        when(interviewEvaluationRepository
                .findAllByUser_IdOrderBySubmittedAtDesc(8L))
                .thenReturn(List.of(
                        interviewEvaluation(
                                candidate,
                                LocalDateTime.parse("2027-01-01T00:00:00"),
                                33L),
                        interviewEvaluation(
                                candidate,
                                LocalDateTime.parse("2026-12-31T23:59:59"),
                                32L)));
        when(applicationRepository.findByCandidateId(8L)).thenReturn(List.of());
        when(resumeRepository.findByUserIdOrderByUploadedAtDesc(8L))
                .thenReturn(List.of());
        when(profileDetailsRepository.findByUserId(8L))
                .thenReturn(Optional.empty());

        ProgressSnapshotResponse response = service.getProgress(EMAIL);

        assertEquals(2, response.monthlyMetrics().size());
        assertEquals("Dec 2026", response.monthlyMetrics().get(0).monthLabel());
        assertEquals(1, response.monthlyMetrics().get(0).interviewsCount());
        assertNull(response.monthlyMetrics().get(0).averageAtsScore());
        assertEquals("Jan 2027", response.monthlyMetrics().get(1).monthLabel());
        assertEquals(1, response.monthlyMetrics().get(1).interviewsCount());
        assertNull(response.monthlyMetrics().get(1).averageAtsScore());
        verify(interviewEvaluationRepository)
                .findAllByUser_IdOrderBySubmittedAtDesc(8L);
    }

    @Test
    void rejectsNonCandidateProgressBeforeReadingCandidateHistory() {
        candidate.setRole(Role.ADMIN);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getProgress(EMAIL));

        assertEquals(HttpStatus.FORBIDDEN, exception.getStatusCode());
        verify(analysisRepository, never())
                .findAllByUser_IdOrderByAnalyzedAtDesc(8L);
        verify(applicationRepository, never()).findByCandidateId(8L);
        verify(interviewEvaluationRepository, never())
                .findAllByUser_IdOrderBySubmittedAtDesc(8L);
    }

    private InterviewEvaluation interviewEvaluation(
            User owner,
            LocalDateTime submittedAt,
            long id) {
        InterviewEvaluation evaluation = new InterviewEvaluation();
        evaluation.setUser(owner);
        ReflectionTestUtils.setField(evaluation, "id", id);
        ReflectionTestUtils.setField(evaluation, "submittedAt", submittedAt);
        return evaluation;
    }
}
