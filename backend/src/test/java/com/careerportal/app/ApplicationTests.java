package com.careerportal.app;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.ApplicationStatusHistory;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.JobAlert;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.ApplicationStatusHistoryRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.NotificationRepository;
import com.careerportal.app.repository.JobAlertRepository;
import com.careerportal.app.repository.AdminAuditLogRepository;
import com.careerportal.app.service.AdminManagementService;
import com.careerportal.app.service.ApplicationService;
import com.careerportal.app.service.JobAlertProcessingService;
import com.careerportal.app.service.NotificationService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.data.domain.PageRequest;
import java.time.LocalDateTime;

import java.security.SecureRandom;
import java.util.Base64;

@SpringBootTest
class ApplicationTests {

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private JobRepository jobRepository;

    @Autowired
    private ApplicationRepository applicationRepository;

    @Autowired
    private ApplicationStatusHistoryRepository historyRepository;

    @Autowired
    private NotificationRepository notificationRepository;

    @Autowired
    private JobAlertRepository jobAlertRepository;

    @Autowired
    private AdminAuditLogRepository adminAuditLogRepository;

    @Autowired
    private ApplicationService applicationService;

    @Autowired
    private JobAlertProcessingService jobAlertProcessingService;

    @Autowired
    private NotificationService notificationService;

    @Autowired
    private AdminManagementService adminManagementService;

    private static final String TEST_JWT_SECRET = testSecret();
    private static final String TEST_ENCRYPTION_SECRET = testSecret();

    @DynamicPropertySource
    static void testConfiguration(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url",
                () -> "jdbc:h2:mem:careerportal;DB_CLOSE_DELAY=-1");
        registry.add("spring.datasource.driver-class-name",
                () -> "org.h2.Driver");
        registry.add("spring.datasource.username", () -> "sa");
        registry.add("spring.datasource.password", () -> "test-only");
        registry.add("jwt.secret", () -> TEST_JWT_SECRET);
        registry.add("app.encryption.secret", () -> TEST_ENCRYPTION_SECRET);
    }

    @Test
    void contextLoads() {
    }

    @Test
    @Transactional
    void applicationStatusHistoryPersistsWithApplicationActorAndResumeVersion() {
        User candidate = new User();
        candidate.setName("History Test Candidate");
        candidate.setEmail("history-test-candidate@example.com");
        candidate.setPassword("encoded-password");
        candidate.setRole(Role.CANDIDATE);
        candidate.setEmailVerified(true);
        userRepository.saveAndFlush(candidate);

        Job job = new Job();
        job.setTitle("History Test Job");
        job.setCompanyName("Career Portal");
        job.setCreatedBy(candidate);
        job.setStatus(JobStatus.PUBLISHED);
        jobRepository.saveAndFlush(job);

        Application application = new Application();
        application.setCandidate(candidate);
        application.setJob(job);
        application.setResumeId(31L);
        application.setStatus(ApplicationStatus.UNDER_REVIEW);
        applicationRepository.saveAndFlush(application);

        ApplicationStatusHistory history = new ApplicationStatusHistory();
        history.setApplication(application);
        history.setPreviousStatus(ApplicationStatus.APPLIED);
        history.setNewStatus(ApplicationStatus.UNDER_REVIEW);
        history.setChangedBy(candidate);
        history.setResumeVersionId(31L);
        historyRepository.saveAndFlush(history);

        ApplicationStatusHistory persisted = historyRepository
                .findByApplication_IdOrderByChangedAtAscIdAsc(application.getId())
                .get(0);
        org.junit.jupiter.api.Assertions.assertNotNull(persisted.getChangedAt());
        org.junit.jupiter.api.Assertions.assertEquals(
                ApplicationStatus.APPLIED, persisted.getPreviousStatus());
        org.junit.jupiter.api.Assertions.assertEquals(
                ApplicationStatus.UNDER_REVIEW, persisted.getNewStatus());
        org.junit.jupiter.api.Assertions.assertEquals(
                candidate.getId(), persisted.getChangedBy().getId());
        org.junit.jupiter.api.Assertions.assertEquals(31L, persisted.getResumeVersionId());
    }

    @Test
    @Transactional
    void applicationStatusUpdateWritesHistoryAndCandidateNotificationTogether() {
        User candidate = testUser("phase3-status-candidate@example.com", Role.CANDIDATE);
        User admin = testUser("phase3-status-admin@example.com", Role.ADMIN);
        Job job = new Job();
        job.setTitle("Platform Engineer"); job.setCompanyName("Career Portal");
        job.setCreatedBy(admin); job.setStatus(JobStatus.PUBLISHED);
        jobRepository.saveAndFlush(job);
        Application application = new Application();
        application.setCandidate(candidate); application.setJob(job);
        application.setStatus(ApplicationStatus.APPLIED);
        applicationRepository.saveAndFlush(application);

        applicationService.updateApplicationStatus(application.getId(),
                ApplicationStatus.UNDER_REVIEW, admin.getEmail());

        org.junit.jupiter.api.Assertions.assertEquals(1,
                historyRepository.findByApplication_IdOrderByChangedAtAscIdAsc(application.getId()).size());
        var page = notificationService.list(candidate.getEmail(), 0, 20);
        org.junit.jupiter.api.Assertions.assertEquals(1, page.items().size());
        org.junit.jupiter.api.Assertions.assertEquals("APPLICATION", page.items().get(0).relatedEntityType());
        org.junit.jupiter.api.Assertions.assertEquals(application.getId(), page.items().get(0).relatedEntityId());
    }

    @Test
    @Transactional
    void scheduledAlertMatchesPublishedJobsAndDoesNotDuplicateNotifications() {
        User candidate = testUser("phase3-job-alert-candidate@example.com", Role.CANDIDATE);
        User admin = testUser("phase3-job-alert-admin@example.com", Role.ADMIN);
        Job job = new Job();
        job.setTitle("Java Backend Engineer"); job.setDescription("Build APIs");
        job.setCompanyName("Career Portal"); job.setLocation("Remote");
        job.setEmploymentType("Full-time"); job.setExperienceLevel("Mid-level");
        job.setRequiredSkills("Java, PostgreSQL"); job.setCreatedBy(admin);
        job.setStatus(JobStatus.PUBLISHED);
        jobRepository.saveAndFlush(job);
        JobAlert alert = new JobAlert();
        alert.setUser(candidate); alert.setName("Java roles"); alert.setKeywords("java");
        alert.setLastProcessedAt(job.getPublishedAt().minusSeconds(1));
        jobAlertRepository.saveAndFlush(alert);

        jobAlertProcessingService.process(alert.getId());
        jobAlertProcessingService.process(alert.getId());

        org.junit.jupiter.api.Assertions.assertEquals(1,
                notificationRepository.countByRecipientIdAndReadStatusFalse(candidate.getId()));
        org.junit.jupiter.api.Assertions.assertEquals(1,
                notificationService.list(candidate.getEmail(), 0, 20).items().size());
    }

    @Test
    @Transactional
    void trendingQueryCountsRecentNonWithdrawnApplicationsAndFiltersUnavailableJobs() {
        User candidateOne = testUser("phase4-trending-one@example.com", Role.CANDIDATE);
        User candidateTwo = testUser("phase4-trending-two@example.com", Role.CANDIDATE);
        User admin = testUser("phase4-trending-admin@example.com", Role.ADMIN);

        Job trending = publishedJob("Active trending job", admin);
        Job rejected = publishedJob("Rejected job", admin);
        rejected.setModerationStatus(JobModerationStatus.REJECTED);
        Job expired = publishedJob("Expired job", admin);
        expired.setExpiresAt(LocalDateTime.now().minusDays(1));
        jobRepository.saveAllAndFlush(java.util.List.of(trending, rejected, expired));

        application(candidateOne, trending, ApplicationStatus.APPLIED);
        application(candidateTwo, trending, ApplicationStatus.WITHDRAWN);
        application(candidateOne, rejected, ApplicationStatus.APPLIED);
        application(candidateTwo, expired, ApplicationStatus.APPLIED);

        var result = applicationRepository.findTrendingJobs(LocalDateTime.now().minusDays(30),
                LocalDateTime.now(), ApplicationStatus.WITHDRAWN, JobStatus.PUBLISHED,
                JobModerationStatus.APPROVED, PageRequest.of(0, 20));

        org.junit.jupiter.api.Assertions.assertEquals(1, result.getTotalElements());
        org.junit.jupiter.api.Assertions.assertEquals(trending.getId(), result.getContent().get(0).getJobId());
        org.junit.jupiter.api.Assertions.assertEquals(1L, result.getContent().get(0).getApplicationCount());
    }

    @Test
    @Transactional
    void adminMutationsPersistAuditRecords() {
        User admin = testUser("phase4-audit-admin@example.com", Role.ADMIN);
        User candidate = testUser("phase4-audit-candidate@example.com", Role.CANDIDATE);
        adminManagementService.changeUserStatus(candidate.getId(), AccountStatus.SUSPENDED, admin.getEmail());

        Job job = publishedJob("Audit moderation job", admin);
        jobRepository.saveAndFlush(job);
        adminManagementService.moderateJob(job.getId(), JobModerationStatus.REJECTED, admin.getEmail());

        var logs = adminAuditLogRepository.findAllByOrderByCreatedAtDescIdDesc(PageRequest.of(0, 10));
        org.junit.jupiter.api.Assertions.assertTrue(logs.getContent().stream()
                .anyMatch(log -> log.getAction().equals("USER_STATUS_CHANGED")
                        && log.getTargetId().equals(candidate.getId())));
        org.junit.jupiter.api.Assertions.assertTrue(logs.getContent().stream()
                .anyMatch(log -> log.getAction().equals("JOB_MODERATION_CHANGED")
                        && log.getTargetId().equals(job.getId())));
    }

    private Job publishedJob(String title, User admin) {
        Job job = new Job();
        job.setTitle(title);
        job.setCompanyName("Career Portal");
        job.setCreatedBy(admin);
        job.setStatus(JobStatus.PUBLISHED);
        return job;
    }

    private void application(User candidate, Job job, ApplicationStatus status) {
        Application application = new Application();
        application.setCandidate(candidate);
        application.setJob(job);
        application.setStatus(status);
        applicationRepository.saveAndFlush(application);
    }

    private User testUser(String email, Role role) {
        User user = new User();
        user.setName("Phase 3 Test User"); user.setEmail(email);
        user.setPassword("encoded-password"); user.setRole(role); user.setEmailVerified(true);
        return userRepository.saveAndFlush(user);
    }

    private static String testSecret() {
        byte[] key = new byte[32];
        new SecureRandom().nextBytes(key);
        return Base64.getEncoder().encodeToString(key);
    }
}
