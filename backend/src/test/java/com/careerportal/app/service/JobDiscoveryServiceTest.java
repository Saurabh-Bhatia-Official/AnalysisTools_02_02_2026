package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.TrendingJobProjection;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.mockito.junit.jupiter.MockitoExtension;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class JobDiscoveryServiceTest {
    @Mock JobRepository jobs;
    @Mock ApplicationRepository applications;
    @Mock SavedJobRepository savedJobs;
    @Mock UserRepository users;
    @Mock JobMatchService matching;

    @Test void ranksBySkillFitAndExcludesSavedOrAppliedJobs() throws Exception {
        User candidate = candidate();
        Job strong = job(1L, "Java, Spring");
        Job weak = job(2L, "Java, Python, React");
        Job saved = job(3L, "Java");
        Job applied = job(4L, "Spring");
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        when(matching.skillsForCandidate(9L, null)).thenReturn(List.of("java", "spring"));
        when(jobs.findEligiblePublishedJobs(any())).thenReturn(List.of(weak, saved, applied, strong));
        when(savedJobs.findSavedJobIds(9L, List.of(2L, 3L, 4L, 1L))).thenReturn(List.of(3L));
        Application application = new Application();
        application.setJob(applied);
        when(applications.findByCandidateIdAndJobIdIn(9L, List.of(2L, 3L, 4L, 1L)))
                .thenReturn(List.of(application));
        when(matching.matchScore(strong, 9L, List.of("java", "spring"))).thenReturn(100);
        when(matching.matchScore(weak, 9L, List.of("java", "spring"))).thenReturn(35);
        when(matching.toCandidateJob(strong, 9L, List.of("java", "spring"), false, false, null))
                .thenReturn(JobResponse.from(strong, List.of("java", "spring"), false, false, null));
        when(matching.toCandidateJob(weak, 9L, List.of("java", "spring"), false, false, null))
                .thenReturn(JobResponse.from(weak, List.of("java", "spring"), false, false, null));

        var result = new JobDiscoveryService(jobs, applications, savedJobs, users, matching)
                .recommendations(candidate.getEmail(), null, 0, 20);

        assertEquals(List.of(1L, 2L), result.items().stream()
                .map(item -> item.job().id()).toList());
        assertEquals(100, result.items().get(0).relevanceScore());
        assertEquals(2, result.totalElements());

        var secondPage = new JobDiscoveryService(jobs, applications, savedJobs, users, matching)
                .recommendations(candidate.getEmail(), null, 1, 1);
        assertEquals(1, secondPage.items().size());
        assertEquals(1, secondPage.page());
        assertEquals(2, secondPage.totalElements());
    }

    @Test void trendingUsesApplicationCountsAndCapsTheRequestedWindow() throws Exception {
        User candidate = candidate();
        Job job = job(7L, "Java");
        TrendingJobProjection projection = mock(TrendingJobProjection.class);
        when(projection.getJobId()).thenReturn(7L);
        when(projection.getApplicationCount()).thenReturn(23L);
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        when(applications.findTrendingJobs(any(), any(), any(), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(projection), PageRequest.of(0, 20), 1));
        when(jobs.findAllById(List.of(7L))).thenReturn(List.of(job));
        when(matching.skillsForCandidate(9L, null)).thenReturn(List.of("Java"));
        when(savedJobs.findSavedJobIds(9L, List.of(7L))).thenReturn(List.of());
        when(applications.findByCandidateIdAndJobIdIn(9L, List.of(7L))).thenReturn(List.of());

        var result = new JobDiscoveryService(jobs, applications, savedJobs, users, matching)
                .trending(candidate.getEmail(), 999, 0, 20);

        assertEquals(23, result.items().get(0).applicationCount());
        assertEquals(90, result.items().get(0).periodDays());
        verify(applications).findTrendingJobs(any(), any(), any(), any(), any(), eq(PageRequest.of(0, 20)));
    }

    @Test void doesNotReturnUnmatchedJobsAsPersonalizedRecommendations() throws Exception {
        User candidate = candidate();
        when(users.findByEmail(candidate.getEmail())).thenReturn(Optional.of(candidate));
        when(matching.skillsForCandidate(9L, null)).thenReturn(List.of());
        when(jobs.findEligiblePublishedJobs(any())).thenReturn(List.of(job(1L, "Java")));

        var result = new JobDiscoveryService(jobs, applications, savedJobs, users, matching)
                .recommendations(candidate.getEmail(), null, 0, 20);

        assertTrue(result.items().isEmpty());
    }

    private User candidate() {
        User candidate = new User();
        candidate.setId(9L);
        candidate.setEmail("candidate@example.com");
        candidate.setRole(Role.CANDIDATE);
        return candidate;
    }

    private Job job(Long id, String skills) {
        Job job = new Job();
        job.setId(id);
        job.setTitle("Engineer " + id);
        job.setCompanyName("Company");
        job.setLocation("Remote");
        job.setRequiredSkills(skills);
        job.setStatus(com.careerportal.app.model.JobStatus.PUBLISHED);
        job.setModerationStatus(com.careerportal.app.model.JobModerationStatus.APPROVED);
        return job;
    }
}
