package com.careerportal.app.service;

import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.SavedJob;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class DashboardServiceTest {

    private static final String EMAIL = "candidate@example.com";

    @Mock
    private UserRepository userRepository;
    @Mock
    private JobRepository jobRepository;
    @Mock
    private ApplicationRepository applicationRepository;
    @Mock
    private ResumeRepository resumeRepository;
    @Mock
    private SavedJobRepository savedJobRepository;
    @Mock
    private AIResumeAnalysisRepository analysisRepository;

    private DashboardService service;
    private User candidate;

    @BeforeEach
    void setUp() {
        service = new DashboardService(
                userRepository,
                jobRepository,
                applicationRepository,
                resumeRepository,
                savedJobRepository,
                analysisRepository,
                new ObjectMapper());
        candidate = new User();
        candidate.setId(8L);
        candidate.setEmail(EMAIL);
        candidate.setRole(Role.CANDIDATE);
    }

    @Test
    void candidateDashboardAggregatesOnlyAuthenticatedCandidatesData() {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.countByCandidateId(8L)).thenReturn(4L);
        when(resumeRepository.countByUserId(8L)).thenReturn(2L);
        when(savedJobRepository.countByCandidateId(8L)).thenReturn(3L);
        when(analysisRepository.countByUser_Id(8L)).thenReturn(5L);
        AIResumeAnalysisRecord analysis = new AIResumeAnalysisRecord();
        analysis.setResult("{\"atsScore\":86.5}");
        when(analysisRepository.findTop5ByUser_IdOrderByAnalyzedAtDesc(8L))
                .thenReturn(List.of(analysis));
        Job saved = new Job();
        saved.setId(21L);
        saved.setTitle("Backend Engineer");
        saved.setCompanyName("Acme");
        SavedJob savedJob = new SavedJob();
        savedJob.setJob(saved);
        when(savedJobRepository.findTop5ByCandidateIdOrderBySavedAtDesc(8L))
                .thenReturn(List.of(savedJob));

        DashboardResponse response = service.getCandidateDashboard(EMAIL);

        assertEquals(2, response.getTotalResumes());
        assertEquals(4, response.getAppliedJobs());
        assertEquals(3, response.getSavedJobs());
        assertEquals(5, response.getTotalAnalyses());
        assertEquals(86.5, response.getLatestAtsScore());
        assertTrue(response.getRecentActivity().stream()
                .anyMatch(item -> "SAVED_JOB".equals(item.type())
                        && "Backend Engineer".equals(item.title())));
        verify(applicationRepository).countByCandidateId(8L);
        verify(resumeRepository).countByUserId(8L);
        verify(savedJobRepository).countByCandidateId(8L);
        verify(analysisRepository).countByUser_Id(8L);
    }

    @Test
    void rejectsNonCandidateDashboardAccessBeforeLoadingStatistics() {
        candidate.setRole(Role.ADMIN);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getCandidateDashboard(EMAIL));

        assertEquals(HttpStatus.FORBIDDEN, exception.getStatusCode());
        verify(applicationRepository,
                org.mockito.Mockito.never()).countByCandidateId(8L);
    }

    @Test
    void adminDashboardIncludesSuspendedAdminsAndModerationBreakdown() {
        when(userRepository.count()).thenReturn(10L);
        when(userRepository.countByAccountStatus(AccountStatus.ACTIVE)).thenReturn(8L);
        when(userRepository.countByAccountStatus(AccountStatus.SUSPENDED)).thenReturn(2L);
        when(userRepository.countByRole(Role.CANDIDATE)).thenReturn(9L);
        when(userRepository.countByRole(Role.ADMIN)).thenReturn(1L);
        when(jobRepository.count()).thenReturn(6L);
        when(jobRepository.countByStatus(JobStatus.PUBLISHED)).thenReturn(4L);
        when(jobRepository.countByModerationStatus(JobModerationStatus.APPROVED)).thenReturn(4L);
        when(jobRepository.countByModerationStatus(JobModerationStatus.REJECTED)).thenReturn(1L);
        when(jobRepository.countByModerationStatus(JobModerationStatus.SUSPENDED)).thenReturn(1L);
        when(applicationRepository.count()).thenReturn(4L);
        when(applicationRepository.countByAnalysisIdIsNotNull()).thenReturn(1L);
        when(applicationRepository.countByAnalysisIdIsNull()).thenReturn(3L);

        DashboardResponse response = service.getAdminDashboard();

        assertEquals(10, response.getTotalUsers());
        assertEquals(8, response.getActiveUsers());
        assertEquals(2, response.getSuspendedUsers());
        assertEquals(9, response.getTotalCandidates());
        assertEquals(1, response.getTotalAdmins());
        assertEquals(4, response.getApprovedJobs());
        assertEquals(1, response.getRejectedJobs());
        assertEquals(1, response.getSuspendedJobs());
        assertEquals(25.0, response.getAiAnalysisAdoptionRate());
    }

    @Test
    void adminDashboardFiltersByDateRangeAndRejectsInvertedRange() {
        LocalDate from = LocalDate.of(2026, 12, 1);
        LocalDate to = LocalDate.of(2026, 12, 23);
        when(userRepository.countByCreatedAtBetween(any(LocalDateTime.class), any(LocalDateTime.class)))
                .thenReturn(3L);
        when(applicationRepository.countByAppliedAtBetween(any(LocalDateTime.class), any(LocalDateTime.class)))
                .thenReturn(2L);
        when(applicationRepository.countByStatusAndAppliedAtBetween(
                eq(ApplicationStatus.SHORTLISTED), any(LocalDateTime.class), any(LocalDateTime.class)))
                .thenReturn(1L);
        when(applicationRepository.countByAnalysisIdIsNotNullAndAppliedAtBetween(
                any(LocalDateTime.class), any(LocalDateTime.class))).thenReturn(1L);
        when(applicationRepository.countByAnalysisIdIsNullAndAppliedAtBetween(
                any(LocalDateTime.class), any(LocalDateTime.class))).thenReturn(1L);

        DashboardResponse filtered = service.getAdminDashboard(from, to);

        assertEquals(from, filtered.getFilterFrom());
        assertEquals(to, filtered.getFilterTo());
        assertEquals(3, filtered.getTotalUsers());
        assertEquals(1, filtered.getShortlistedApplications());
        assertEquals(50.0, filtered.getAiAnalysisAdoptionRate());

        ResponseStatusException error = assertThrows(ResponseStatusException.class,
                () -> service.getAdminDashboard(to, from));
        assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    }
}
