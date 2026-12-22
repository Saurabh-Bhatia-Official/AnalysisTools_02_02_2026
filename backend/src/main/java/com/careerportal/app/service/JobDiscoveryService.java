package com.careerportal.app.service;

import com.careerportal.app.dto.JobRecommendationResponse;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.PagedResponse;
import com.careerportal.app.dto.TrendingJobResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.TrendingJobProjection;
import com.careerportal.app.repository.UserRepository;
import java.io.IOException;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class JobDiscoveryService {
    private final JobRepository jobs;
    private final ApplicationRepository applications;
    private final SavedJobRepository savedJobs;
    private final UserRepository users;
    private final JobMatchService jobMatchService;

    public JobDiscoveryService(JobRepository jobs, ApplicationRepository applications,
            SavedJobRepository savedJobs, UserRepository users, JobMatchService jobMatchService) {
        this.jobs = jobs;
        this.applications = applications;
        this.savedJobs = savedJobs;
        this.users = users;
        this.jobMatchService = jobMatchService;
    }

    @Transactional(readOnly = true)
    public PagedResponse<JobRecommendationResponse> recommendations(String email,
            Long resumeId, int page, int size) throws IOException {
        User candidate = candidate(email);
        List<String> candidateSkills = jobMatchService.skillsForCandidate(candidate.getId(), resumeId);
        List<Job> available = jobs.findEligiblePublishedJobs(LocalDateTime.now());
        Set<Long> excluded = savedOrApplied(candidate.getId(), available);
        Set<String> skillSet = normalized(candidateSkills);

        List<JobRecommendationResponse> ranked = available.stream()
                .filter(job -> !excluded.contains(job.getId()))
                .map(job -> {
                    List<String> required = JobResponse.parseSkills(job.getRequiredSkills());
                    List<String> matched = required.stream()
                            .filter(skill -> skillSet.contains(normalize(skill))).toList();
                    int score = percent(matched.size(), required.size());
                    String reason = "Matches " + matched.size() + " of "
                            + required.size() + " required skills";
                    return new JobRecommendationResponse(
                            JobResponse.from(job, candidateSkills, false, false, null), score, reason);
                })
                .filter(response -> response.relevanceScore() > 0)
                .sorted(recommendationOrder())
                .toList();
        return page(ranked, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<JobRecommendationResponse> similar(Long jobId, String email,
            Long resumeId, int page, int size) throws IOException {
        User candidate = candidate(email);
        LocalDateTime now = LocalDateTime.now();
        Job target = jobs.findEligiblePublishedById(jobId, now).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Job not found."));
        List<String> candidateSkills = jobMatchService.skillsForCandidate(candidate.getId(), resumeId);
        Set<String> candidateSet = normalized(candidateSkills);
        Set<String> targetSkills = normalized(JobResponse.parseSkills(target.getRequiredSkills()));
        List<Job> available = jobs.findEligiblePublishedJobs(now);
        Set<Long> excluded = savedOrApplied(candidate.getId(), available);

        List<JobRecommendationResponse> ranked = available.stream()
                .filter(job -> !job.getId().equals(jobId) && !excluded.contains(job.getId()))
                .map(job -> {
                    List<String> required = JobResponse.parseSkills(job.getRequiredSkills());
                    Set<String> requiredSet = normalized(required);
                    Set<String> shared = new HashSet<>(targetSkills);
                    shared.retainAll(requiredSet);
                    Set<String> union = new HashSet<>(targetSkills);
                    union.addAll(requiredSet);
                    long candidateMatches = requiredSet.stream().filter(candidateSet::contains).count();
                    int candidateScore = percent((int) candidateMatches, requiredSet.size());
                    int overlapScore = percent(shared.size(), union.size());
                    int relevance = (int) Math.round(overlapScore * 0.7 + candidateScore * 0.3);
                    return new ScoredSimilar(job, relevance, shared.size(), candidateMatches,
                            candidateSkills);
                })
                .filter(item -> item.sharedSkillCount > 0 || item.candidateMatchCount > 0)
                .sorted(Comparator.comparingInt(ScoredSimilar::score).reversed()
                        .thenComparing(item -> item.job.getPublishedAt(),
                                Comparator.nullsLast(Comparator.reverseOrder()))
                        .thenComparing(item -> item.job.getId(), Comparator.reverseOrder()))
                .map(item -> new JobRecommendationResponse(
                        JobResponse.from(item.job, item.candidateSkills, false, false, null),
                        item.score,
                        item.sharedSkillCount > 0
                                ? "Shares " + item.sharedSkillCount + " skill(s) with this job"
                                : "Matches " + item.candidateMatchCount + " of your skills"))
                .toList();
        return page(ranked, page, size);
    }

    @Transactional(readOnly = true)
    public PagedResponse<TrendingJobResponse> trending(String email, int days,
            int page, int size) throws IOException {
        User candidate = candidate(email);
        int period = Math.max(1, Math.min(90, days));
        int safePage = Math.max(0, page);
        int safeSize = Math.max(1, Math.min(100, size));
        LocalDateTime now = LocalDateTime.now();
        Page<TrendingJobProjection> result = applications.findTrendingJobs(
                now.minusDays(period), now,
                com.careerportal.app.model.ApplicationStatus.WITHDRAWN,
                com.careerportal.app.model.JobStatus.PUBLISHED,
                com.careerportal.app.model.JobModerationStatus.APPROVED,
                PageRequest.of(safePage, safeSize));
        List<Long> ids = result.getContent().stream().map(TrendingJobProjection::getJobId).toList();
        Map<Long, Job> jobById = jobs.findAllById(ids).stream()
                .collect(Collectors.toMap(Job::getId, Function.identity()));
        List<String> candidateSkills = jobMatchService.skillsForCandidate(candidate.getId(), null);
        Set<Long> saved = ids.isEmpty() ? Set.of()
                : Set.copyOf(savedJobs.findSavedJobIds(candidate.getId(), ids));
        Map<Long, Application> applied = ids.isEmpty() ? Map.of()
                : applications.findByCandidateIdAndJobIdIn(candidate.getId(), ids).stream()
                        .collect(Collectors.toMap(a -> a.getJob().getId(), Function.identity()));
        List<TrendingJobResponse> items = new ArrayList<>();
        for (TrendingJobProjection projection : result.getContent()) {
            Job job = jobById.get(projection.getJobId());
            if (job == null || !job.isAvailableAt(now)) continue;
            Application application = applied.get(job.getId());
            items.add(new TrendingJobResponse(
                    JobResponse.from(job, candidateSkills, saved.contains(job.getId()),
                            application != null, application == null ? null : application.getStatus()),
                    projection.getApplicationCount(), period));
        }
        return new PagedResponse<>(items, result.getNumber(), result.getSize(),
                result.getTotalElements(), result.getTotalPages(), result.hasNext());
    }

    private Set<Long> savedOrApplied(Long candidateId, List<Job> available) {
        if (available.isEmpty()) return Set.of();
        List<Long> ids = available.stream().map(Job::getId).toList();
        Set<Long> saved = new HashSet<>(savedJobs.findSavedJobIds(candidateId, ids));
        applications.findByCandidateIdAndJobIdIn(candidateId, ids)
                .forEach(application -> saved.add(application.getJob().getId()));
        return saved;
    }

    private Comparator<JobRecommendationResponse> recommendationOrder() {
        return Comparator.comparingInt(JobRecommendationResponse::relevanceScore).reversed()
                .thenComparing(response -> response.job().postedAt(),
                        Comparator.nullsLast(Comparator.reverseOrder()))
                .thenComparing(response -> response.job().id(), Comparator.reverseOrder());
    }

    private Set<String> normalized(List<String> skills) {
        return skills.stream().map(this::normalize).filter(skill -> !skill.isEmpty())
                .collect(Collectors.toSet());
    }

    private String normalize(String skill) {
        return skill == null ? "" : skill.trim().toLowerCase(java.util.Locale.ROOT);
    }

    private int percent(int matched, int total) {
        return total == 0 ? 0 : (int) Math.round(matched * 100.0 / total);
    }

    private <T> PagedResponse<T> page(List<T> items, int page, int size) {
        int safePage = Math.max(0, page);
        int safeSize = Math.max(1, Math.min(100, size));
        long total = items.size();
        int from = Math.min(items.size(), safePage * safeSize);
        int to = Math.min(items.size(), from + safeSize);
        int totalPages = (int) Math.ceil(total / (double) safeSize);
        return new PagedResponse<>(items.subList(from, to), safePage, safeSize,
                total, totalPages, to < total);
    }

    private User candidate(String email) {
        User user = users.findByEmail(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found."));
        if (!user.isActive() || user.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Only active candidates can access job recommendations.");
        }
        return user;
    }

    private record ScoredSimilar(Job job, int score, long sharedSkillCount,
            long candidateMatchCount, List<String> candidateSkills) { }
}
