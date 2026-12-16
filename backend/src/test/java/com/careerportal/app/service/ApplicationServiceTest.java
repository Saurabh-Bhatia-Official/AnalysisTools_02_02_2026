package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;

import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ApplicationServiceTest {

    private static final String CANDIDATE_EMAIL = "candidate@example.com";

    @Mock
    private ApplicationRepository applicationRepository;

    @Mock
    private JobRepository jobRepository;

    @Mock
    private ResumeRepository resumeRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private ApplicationService applicationService;

    private User candidate;
    private Job job;
    private Resume resume;

    @BeforeEach
    void setUp() {
        candidate = new User();
        candidate.setId(8L);
        candidate.setEmail(CANDIDATE_EMAIL);
        candidate.setRole(Role.CANDIDATE);

        job = new Job();
        job.setId(19L);
        job.setStatus(JobStatus.PUBLISHED);

        resume = new Resume();
        ReflectionTestUtils.setField(resume, "id", 31L);
        resume.setUser(candidate);
    }

    @Test
    void appliesWithTheRequestedResumeOwnedByTheCandidate() {
        when(userRepository.findByEmail(CANDIDATE_EMAIL))
                .thenReturn(Optional.of(candidate));
        when(jobRepository.findById(19L)).thenReturn(Optional.of(job));
        when(applicationRepository.existsByCandidateIdAndJobId(8L, 19L))
                .thenReturn(false);
        when(resumeRepository.findByIdAndUserId(31L, 8L))
                .thenReturn(Optional.of(resume));
        when(applicationRepository.save(any(Application.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Application application =
                applicationService.applyForJob(19L, 31L, CANDIDATE_EMAIL);

        assertSame(candidate, application.getCandidate());
        assertSame(job, application.getJob());
        assertEquals(31L, application.getResumeId());
        verify(applicationRepository).save(application);
    }

    @Test
    void defaultsToTheCandidatesMostRecentResumeWhenNoneIsSelected() {
        when(userRepository.findByEmail(CANDIDATE_EMAIL))
                .thenReturn(Optional.of(candidate));
        when(jobRepository.findById(19L)).thenReturn(Optional.of(job));
        when(applicationRepository.existsByCandidateIdAndJobId(8L, 19L))
                .thenReturn(false);
        when(resumeRepository.findByUserIdOrderByUploadedAtDesc(8L))
                .thenReturn(List.of(resume));
        when(applicationRepository.save(any(Application.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Application application =
                applicationService.applyForJob(19L, null, CANDIDATE_EMAIL);

        assertEquals(31L, application.getResumeId());
    }

    @Test
    void rejectsAResumeThatDoesNotBelongToTheCandidate() {
        when(userRepository.findByEmail(CANDIDATE_EMAIL))
                .thenReturn(Optional.of(candidate));
        when(jobRepository.findById(19L)).thenReturn(Optional.of(job));
        when(applicationRepository.existsByCandidateIdAndJobId(8L, 19L))
                .thenReturn(false);
        when(resumeRepository.findByIdAndUserId(31L, 8L))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.applyForJob(19L, 31L, CANDIDATE_EMAIL));

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
        verify(applicationRepository, never()).save(any(Application.class));
    }

    @Test
    void scopesApplicationDetailsToTheAuthenticatedCandidate() {
        when(userRepository.findByEmail(CANDIDATE_EMAIL))
                .thenReturn(Optional.of(candidate));
        when(applicationRepository.findByIdAndCandidateId(77L, 8L))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.getMyApplicationById(77L, CANDIDATE_EMAIL));

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
        verify(applicationRepository).findByIdAndCandidateId(77L, 8L);
    }
}
