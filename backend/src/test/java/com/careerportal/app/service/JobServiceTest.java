package com.careerportal.app.service;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.SavedJob;
import com.careerportal.app.model.User;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.UserRepository;

import java.io.IOException;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class JobServiceTest {

    private static final String ADMIN_EMAIL = "admin@example.com";

    @Mock
    private JobRepository jobRepository;

    @Mock
    private ApplicationRepository applicationRepository;

    @Mock
    private SavedJobRepository savedJobRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private JobMatchService jobMatchService;

    @InjectMocks
    private JobService jobService;

    private User admin;
    private Job job;

    @BeforeEach
    void setUp() {
        admin = new User();
        admin.setId(3L);
        admin.setEmail(ADMIN_EMAIL);
        admin.setRole(Role.ADMIN);

        job = new Job();
        job.setId(24L);
        job.setCreatedBy(admin);
    }

    @Test
    void adminCanDeleteAnOwnedJobWithoutApplications() {
        when(userRepository.findByEmail(ADMIN_EMAIL)).thenReturn(Optional.of(admin));
        when(jobRepository.findByIdAndCreatedById(24L, 3L))
                .thenReturn(Optional.of(job));
        when(applicationRepository.existsByJobId(24L)).thenReturn(false);

        assertDoesNotThrow(() -> jobService.deleteJob(24L, ADMIN_EMAIL));

        verify(jobRepository).delete(job);
        verify(savedJobRepository).deleteAllByJobId(24L);
    }

    @Test
    void jobWithApplicationsCannotBeDeleted() {
        when(userRepository.findByEmail(ADMIN_EMAIL)).thenReturn(Optional.of(admin));
        when(jobRepository.findByIdAndCreatedById(24L, 3L))
                .thenReturn(Optional.of(job));
        when(applicationRepository.existsByJobId(24L)).thenReturn(true);

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> jobService.deleteJob(24L, ADMIN_EMAIL));

        assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        verify(jobRepository, never()).delete(job);
    }

    @Test
    void adminCannotDeleteAnotherAdministratorsJob() {
        when(userRepository.findByEmail(ADMIN_EMAIL)).thenReturn(Optional.of(admin));
        when(jobRepository.findByIdAndCreatedById(24L, 3L))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> jobService.deleteJob(24L, ADMIN_EMAIL));

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
    }

    @Test
    void repeatedSavesRemainIdempotentAndReturnSavedState() throws IOException {
        User candidate = new User();
        candidate.setId(8L);
        candidate.setEmail("candidate@example.com");
        candidate.setRole(Role.CANDIDATE);
        job.setStatus(JobStatus.PUBLISHED);

        when(userRepository.findByEmail(candidate.getEmail()))
                .thenReturn(Optional.of(candidate));
        when(jobRepository.findById(24L)).thenReturn(Optional.of(job));
        when(savedJobRepository.insertIfAbsent(8L, 24L)).thenReturn(1, 0);
        when(savedJobRepository.findSavedJobIds(8L, List.of(24L)))
                .thenReturn(List.of(24L));
        when(applicationRepository.findByCandidateIdAndJobIdIn(8L, List.of(24L)))
                .thenReturn(List.of());
        when(jobMatchService.skillsForCandidate(8L, null)).thenReturn(List.of());
        when(jobMatchService.toCandidateJob(job, 8L, List.of(), true, false, null))
                .thenReturn(JobResponse.from(job, List.of(), true, false, null));

        var firstSave = jobService.saveJob(24L, candidate.getEmail());
        var repeatedSave = jobService.saveJob(24L, candidate.getEmail());

        assertTrue(firstSave.isSaved());
        assertTrue(repeatedSave.isSaved());
        verify(savedJobRepository, times(2)).insertIfAbsent(8L, 24L);
    }

    @Test
    void savedJobsAreScopedToCandidateAndMarkedSaved() throws IOException {
        User candidate = new User();
        candidate.setId(8L);
        candidate.setEmail("candidate@example.com");
        candidate.setRole(Role.CANDIDATE);
        job.setStatus(JobStatus.PUBLISHED);
        SavedJob savedJob = new SavedJob();
        savedJob.setJob(job);

        when(userRepository.findByEmail(candidate.getEmail()))
                .thenReturn(Optional.of(candidate));
        when(savedJobRepository.findByCandidateIdOrderBySavedAtDesc(8L))
                .thenReturn(List.of(savedJob));
        when(savedJobRepository.findSavedJobIds(8L, List.of(24L)))
                .thenReturn(List.of(24L));
        when(applicationRepository.findByCandidateIdAndJobIdIn(8L, List.of(24L)))
                .thenReturn(List.of());
        when(jobMatchService.skillsForCandidate(8L, null)).thenReturn(List.of());
        when(jobMatchService.toCandidateJob(job, 8L, List.of(), true, false, null))
                .thenReturn(JobResponse.from(job, List.of(), true, false, null));

        var savedJobs = jobService.getSavedJobs(candidate.getEmail(), null);

        assertEquals(1, savedJobs.size());
        assertTrue(savedJobs.get(0).isSaved());
    }

    @Test
    void unsaveDeletesOnlyTheAuthenticatedCandidatesSave() {
        User candidate = new User();
        candidate.setId(8L);
        candidate.setEmail("candidate@example.com");
        candidate.setRole(Role.CANDIDATE);
        when(userRepository.findByEmail(candidate.getEmail()))
                .thenReturn(Optional.of(candidate));

        jobService.unsaveJob(24L, candidate.getEmail());

        verify(savedJobRepository).deleteByCandidateIdAndJobId(8L, 24L);
    }
}
