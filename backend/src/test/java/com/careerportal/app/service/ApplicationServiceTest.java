package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.ApplicationStatusHistory;
import com.careerportal.app.dto.ApplicationHistoryResponse;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.ApplicationStatusHistoryRepository;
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
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.ArgumentCaptor.forClass;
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
    private ApplicationStatusHistoryRepository historyRepository;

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
        when(applicationRepository.saveAndFlush(any(Application.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Application application =
                applicationService.applyForJob(19L, 31L, CANDIDATE_EMAIL);

        assertSame(candidate, application.getCandidate());
        assertSame(job, application.getJob());
        assertEquals(31L, application.getResumeId());
        verify(applicationRepository).saveAndFlush(application);
        org.mockito.ArgumentCaptor<ApplicationStatusHistory> history =
                forClass(ApplicationStatusHistory.class);
        verify(historyRepository).save(history.capture());
        assertNull(history.getValue().getPreviousStatus());
        assertEquals(ApplicationStatus.APPLIED, history.getValue().getNewStatus());
        assertSame(candidate, history.getValue().getChangedBy());
        assertEquals(31L, history.getValue().getResumeVersionId());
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
        when(applicationRepository.saveAndFlush(any(Application.class)))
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

    @Test
    void candidateCanWithdrawAnActiveApplicationAndTheChangeIsAudited() {
        Application application = application(ApplicationStatus.UNDER_REVIEW);
        when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.findByIdAndCandidateIdForUpdate(77L, 8L))
                .thenReturn(Optional.of(application));
        when(applicationRepository.save(application)).thenReturn(application);

        Application withdrawn = applicationService.withdrawApplication(77L, CANDIDATE_EMAIL);

        assertEquals(ApplicationStatus.WITHDRAWN, withdrawn.getStatus());
        verify(applicationRepository).findByIdAndCandidateIdForUpdate(77L, 8L);
        org.mockito.ArgumentCaptor<ApplicationStatusHistory> history =
                forClass(ApplicationStatusHistory.class);
        verify(historyRepository).save(history.capture());
        assertEquals(ApplicationStatus.UNDER_REVIEW, history.getValue().getPreviousStatus());
        assertEquals(ApplicationStatus.WITHDRAWN, history.getValue().getNewStatus());
        assertSame(candidate, history.getValue().getChangedBy());
    }

    @Test
    void candidateCannotWithdrawAnApplicationTheyDoNotOwn() {
        when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.findByIdAndCandidateIdForUpdate(77L, 8L))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.withdrawApplication(77L, CANDIDATE_EMAIL));

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
        verify(applicationRepository, never()).save(any(Application.class));
        verify(historyRepository, never()).save(any(ApplicationStatusHistory.class));
    }

    @Test
    void duplicateWithdrawalIsRejectedWithoutAnotherHistoryEntry() {
        Application application = application(ApplicationStatus.WITHDRAWN);
        when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.findByIdAndCandidateIdForUpdate(77L, 8L))
                .thenReturn(Optional.of(application));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.withdrawApplication(77L, CANDIDATE_EMAIL));

        assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        verify(applicationRepository, never()).save(any(Application.class));
        verify(historyRepository, never()).save(any(ApplicationStatusHistory.class));
    }

    @Test
    void finalApplicationsCannotBeWithdrawn() {
        for (ApplicationStatus status : List.of(
                ApplicationStatus.ACCEPTED, ApplicationStatus.REJECTED)) {
            Application application = application(status);
            when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
            when(applicationRepository.findByIdAndCandidateIdForUpdate(77L, 8L))
                    .thenReturn(Optional.of(application));

            ResponseStatusException exception = assertThrows(
                    ResponseStatusException.class,
                    () -> applicationService.withdrawApplication(77L, CANDIDATE_EMAIL));

            assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        }
        verify(applicationRepository, never()).save(any(Application.class));
        verify(historyRepository, never()).save(any(ApplicationStatusHistory.class));
    }

    @Test
    void adminStatusChangesAreRecordedWithTheAdminAsActor() {
        User admin = new User();
        admin.setId(9L);
        admin.setEmail("admin@example.com");
        admin.setRole(Role.ADMIN);
        Job ownedJob = new Job();
        User owner = new User();
        owner.setId(9L);
        ownedJob.setCreatedBy(owner);
        Application application = application(ApplicationStatus.APPLIED);
        application.setJob(ownedJob);
        when(userRepository.findByEmail(admin.getEmail())).thenReturn(Optional.of(admin));
        when(applicationRepository.findByIdForUpdate(77L)).thenReturn(Optional.of(application));
        when(applicationRepository.save(application)).thenReturn(application);

        applicationService.updateApplicationStatus(
                77L, ApplicationStatus.SHORTLISTED, admin.getEmail());

        org.mockito.ArgumentCaptor<ApplicationStatusHistory> history =
                forClass(ApplicationStatusHistory.class);
        verify(historyRepository).save(history.capture());
        assertEquals(ApplicationStatus.APPLIED, history.getValue().getPreviousStatus());
        assertEquals(ApplicationStatus.SHORTLISTED, history.getValue().getNewStatus());
        assertSame(admin, history.getValue().getChangedBy());
    }

    @Test
    void adminCannotReopenWithdrawnApplication() {
        User admin = new User();
        admin.setId(9L);
        admin.setEmail("admin@example.com");
        admin.setRole(Role.ADMIN);
        Job ownedJob = new Job();
        User owner = new User();
        owner.setId(9L);
        ownedJob.setCreatedBy(owner);
        Application application = application(ApplicationStatus.WITHDRAWN);
        application.setJob(ownedJob);
        when(userRepository.findByEmail(admin.getEmail())).thenReturn(Optional.of(admin));
        when(applicationRepository.findByIdForUpdate(77L)).thenReturn(Optional.of(application));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.updateApplicationStatus(
                        77L, ApplicationStatus.ACCEPTED, admin.getEmail()));

        assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        verify(applicationRepository, never()).save(any(Application.class));
        verify(historyRepository, never()).save(any(ApplicationStatusHistory.class));
    }

    @Test
    void candidateCannotReadAnotherCandidatesApplicationHistory() {
        Application application = application(ApplicationStatus.APPLIED);
        User anotherCandidate = new User();
        anotherCandidate.setId(99L);
        application.setCandidate(anotherCandidate);
        when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.findById(77L)).thenReturn(Optional.of(application));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> applicationService.getApplicationHistory(77L, CANDIDATE_EMAIL));

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
        verify(historyRepository, never())
                .findByApplication_IdOrderByChangedAtAscIdAsc(77L);
    }

    @Test
    void candidateCanReadOwnHistoryWithActorAndResumeVersion() {
        Application application = application(ApplicationStatus.UNDER_REVIEW);
        User admin = new User();
        admin.setId(9L);
        admin.setName("Alex Admin");
        admin.setRole(Role.ADMIN);
        ApplicationStatusHistory history = new ApplicationStatusHistory();
        history.setApplication(application);
        history.setPreviousStatus(ApplicationStatus.APPLIED);
        history.setNewStatus(ApplicationStatus.UNDER_REVIEW);
        history.setChangedBy(admin);
        history.setChangedAt(java.time.LocalDateTime.of(2026, 12, 22, 10, 0));
        history.setResumeVersionId(31L);
        when(userRepository.findByEmail(CANDIDATE_EMAIL)).thenReturn(Optional.of(candidate));
        when(applicationRepository.findById(77L)).thenReturn(Optional.of(application));
        when(historyRepository.findByApplication_IdOrderByChangedAtAscIdAsc(77L))
                .thenReturn(List.of(history));

        List<ApplicationHistoryResponse> result =
                applicationService.getApplicationHistory(77L, CANDIDATE_EMAIL);

        assertEquals(1, result.size());
        assertEquals("APPLIED", result.get(0).previousStatus());
        assertEquals("UNDER_REVIEW", result.get(0).newStatus());
        assertEquals("Alex Admin", result.get(0).changedByName());
        assertEquals(31L, result.get(0).resumeVersionId());
    }

    private Application application(ApplicationStatus status) {
        Application application = new Application();
        ReflectionTestUtils.setField(application, "id", 77L);
        application.setCandidate(candidate);
        application.setJob(job);
        application.setResumeId(31L);
        application.setStatus(status);
        return application;
    }
}
