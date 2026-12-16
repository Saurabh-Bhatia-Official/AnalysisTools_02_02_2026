package com.careerportal.app.service;

import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.model.Role;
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
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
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
        AIResumeAnalysisRecord analysis = new AIResumeAnalysisRecord();
        analysis.setResult("{\"atsScore\":86.5}");
        when(analysisRepository.findAllByUser_IdOrderByAnalyzedAtDesc(8L))
                .thenReturn(List.of(analysis));

        DashboardResponse response = service.getCandidateDashboard(EMAIL);

        assertEquals(2, response.getTotalResumes());
        assertEquals(4, response.getAppliedJobs());
        assertEquals(3, response.getSavedJobs());
        assertEquals(86.5, response.getLatestAtsScore());
        verify(applicationRepository).countByCandidateId(8L);
        verify(resumeRepository).countByUserId(8L);
        verify(savedJobRepository).countByCandidateId(8L);
        verify(analysisRepository).findAllByUser_IdOrderByAnalyzedAtDesc(8L);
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
}
