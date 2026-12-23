package com.careerportal.app.service;

import com.careerportal.app.dto.JobRequest;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.SavedJob;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.time.LocalDateTime;

@Service
public class JobService {

    private final JobRepository jobRepository;
    private final ApplicationRepository applicationRepository;
    private final SavedJobRepository savedJobRepository;
    private final UserRepository userRepository;
    private final JobMatchService jobMatchService;

    public JobService(
            JobRepository jobRepository,
            ApplicationRepository applicationRepository,
            SavedJobRepository savedJobRepository,
            UserRepository userRepository,
            JobMatchService jobMatchService) {
        this.jobRepository = jobRepository;
        this.applicationRepository = applicationRepository;
        this.savedJobRepository = savedJobRepository;
        this.userRepository = userRepository;
        this.jobMatchService = jobMatchService;
    }

    @Transactional
    public JobResponse createJob(JobRequest request, String email) {
        User admin = getAdmin(email);
        validateSalary(request);
        validateExpiry(request);

        Job job = new Job();
        copyRequest(request, job);
        job.setCreatedBy(admin);

        return jobMatchService.toAdminJob(jobRepository.save(job));
    }

    @Transactional
    public JobResponse publishJob(Long jobId, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() == JobStatus.CLOSED) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "Closed job cannot be published again.");
        }
        if (job.getModerationStatus() != JobModerationStatus.APPROVED
                || (job.getExpiresAt() != null && !job.getExpiresAt().isAfter(LocalDateTime.now()))) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "Only approved, unexpired jobs can be published.");
        }

        job.setStatus(JobStatus.PUBLISHED);
        return jobMatchService.toAdminJob(jobRepository.save(job));
    }

    public List<JobResponse> getPublishedJobs(String email, Long resumeId)
            throws IOException {
        User candidate = getCandidate(email);
        List<Job> jobs = jobRepository.findEligiblePublishedJobs(LocalDateTime.now());
        return mapCandidateJobs(jobs, candidate, resumeId);
    }

    @Transactional(readOnly = true)
    public List<JobResponse> getSavedJobs(String email, Long resumeId)
            throws IOException {
        User candidate = getCandidate(email);
        List<Job> jobs = savedJobRepository
                .findByCandidateIdOrderBySavedAtDesc(candidate.getId())
                .stream()
                .map(SavedJob::getJob)
                .filter(job -> job.isAvailableAt(LocalDateTime.now()))
                .toList();
        return mapCandidateJobs(jobs, candidate, resumeId);
    }

    @Transactional
    public JobResponse saveJob(Long jobId, String email) throws IOException {
        User candidate = getCandidate(email);
        Job job = jobRepository.findById(jobId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found."));
        if (!job.isAvailableAt(LocalDateTime.now())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "Only published jobs can be saved.");
        }

        savedJobRepository.insertIfAbsent(candidate.getId(), jobId);
        return mapCandidateJobs(List.of(job), candidate, null).get(0);
    }

    @Transactional
    public void unsaveJob(Long jobId, String email) {
        User candidate = getCandidate(email);
        savedJobRepository.deleteByCandidateIdAndJobId(candidate.getId(), jobId);
    }

    public List<JobResponse> getMyJobs(String email) {
        User admin = getAdmin(email);
        return jobRepository.findByCreatedById(admin.getId()).stream()
                .map(jobMatchService::toAdminJob)
                .toList();
    }

    public JobResponse getJobById(Long jobId, String email, Long resumeId)
            throws IOException {
        User user = findUser(email);
        Job job = jobRepository.findById(jobId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found."));

        if (user.getRole() == Role.ADMIN) {
            return jobMatchService.toAdminJob(getOwnedJob(jobId, user.getId()));
        }
        if (user.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "Access denied.");
        }
        if (!job.isAvailableAt(LocalDateTime.now())) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Job is not available.");
        }

        List<String> resumeSkills =
                jobMatchService.skillsForCandidate(user.getId(), resumeId);
        Application application = applicationRepository
                .findByCandidateIdAndJobId(user.getId(), jobId)
                .orElse(null);
        boolean isSaved = savedJobRepository
                .existsByCandidateIdAndJobId(user.getId(), jobId);
        return jobMatchService.toCandidateJob(job, user.getId(), resumeSkills, isSaved,
                application != null, application == null ? null : application.getStatus());
    }

    @Transactional
    public JobResponse updateJob(
            Long jobId, JobRequest request, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() == JobStatus.CLOSED) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "Closed job cannot be updated.");
        }

        validateSalary(request);
        validateExpiry(request);
        copyRequest(request, job);
        return jobMatchService.toAdminJob(jobRepository.save(job));
    }

    @Transactional
    public void deleteJob(Long jobId, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());
        if (applicationRepository.existsByJobId(jobId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Jobs with applications cannot be deleted; close the job instead.");
        }
        savedJobRepository.deleteAllByJobId(jobId);
        jobRepository.delete(job);
    }

    @Transactional
    public JobResponse closeJob(Long jobId, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() != JobStatus.PUBLISHED && job.getStatus() != JobStatus.PAUSED) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "Only published jobs can be closed.");
        }

        job.setStatus(JobStatus.CLOSED);
        return jobMatchService.toAdminJob(jobRepository.save(job));
    }

    @Transactional
    public JobResponse updateStatus(Long jobId, JobStatus requestedStatus, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());
        JobStatus current = job.getStatus();
        if (requestedStatus == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Job status is required.");
        }
        boolean valid = switch (current) {
            case DRAFT -> requestedStatus == JobStatus.PUBLISHED || requestedStatus == JobStatus.CLOSED;
            case PUBLISHED -> requestedStatus == JobStatus.PAUSED || requestedStatus == JobStatus.CLOSED;
            case PAUSED -> requestedStatus == JobStatus.PUBLISHED || requestedStatus == JobStatus.CLOSED;
            case CLOSED -> false;
        };
        if (!valid) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "The requested job status transition is not allowed.");
        }
        if (requestedStatus == JobStatus.PUBLISHED
                && (job.getModerationStatus() != JobModerationStatus.APPROVED
                    || (job.getExpiresAt() != null && !job.getExpiresAt().isAfter(LocalDateTime.now())))) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "Only approved, unexpired jobs can be published.");
        }
        job.setStatus(requestedStatus);
        return jobMatchService.toAdminJob(jobRepository.save(job));
    }

    @Transactional
    public int archiveExpiredJobs(LocalDateTime now) {
        List<Job> expired = jobRepository.findExpiredActiveJobs(now);
        expired.forEach(job -> job.setStatus(JobStatus.CLOSED));
        jobRepository.saveAll(expired);
        return expired.size();
    }

    public List<JobResponse> searchJobs(
            String keyword,
            String location,
            String employmentType,
            String experienceLevel,
            List<String> requiredSkills,
            Long resumeId,
            String email) throws IOException {
        User candidate = getCandidate(email);
        List<Job> jobs = jobRepository.searchPublishedJobs(
                JobStatus.PUBLISHED,
                keyword,
                location,
                employmentType,
                experienceLevel);

        Set<String> selectedSkills = requiredSkills == null
                ? Set.of()
                : requiredSkills.stream()
                        .map(JobResponse::normalizeSkill)
                        .filter(skill -> !skill.isEmpty())
                        .collect(Collectors.toSet());
        if (!selectedSkills.isEmpty()) {
            jobs = jobs.stream()
                    .filter(job -> JobResponse.parseSkills(job.getRequiredSkills())
                            .stream()
                            .map(JobResponse::normalizeSkill)
                            .collect(Collectors.toSet())
                            .containsAll(selectedSkills))
                    .toList();
        }

        return mapCandidateJobs(jobs, candidate, resumeId);
    }

    private List<JobResponse> mapCandidateJobs(
            List<Job> jobs, User candidate, Long resumeId) throws IOException {
        if (jobs.isEmpty()) {
            return List.of();
        }

        List<String> resumeSkills =
                jobMatchService.skillsForCandidate(candidate.getId(), resumeId);
        List<Long> jobIds = jobs.stream().map(Job::getId).toList();
        Set<Long> savedJobIds = Set.copyOf(
                savedJobRepository.findSavedJobIds(candidate.getId(), jobIds));
        Map<Long, Application> applicationsByJobId = applicationRepository
                .findByCandidateIdAndJobIdIn(candidate.getId(), jobIds)
                .stream()
                .collect(Collectors.toMap(
                        application -> application.getJob().getId(),
                        Function.identity()));

        return jobs.stream()
                .map(job -> {
                    Application application = applicationsByJobId.get(job.getId());
                    return jobMatchService.toCandidateJob(job, candidate.getId(), resumeSkills,
                            savedJobIds.contains(job.getId()), application != null,
                            application == null ? null : application.getStatus());
                })
                .toList();
    }

    private User getAdmin(String email) {
        User admin = findUser(email);
        if (admin.getRole() != Role.ADMIN) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "Only ADMIN can perform this action.");
        }
        return admin;
    }

    private User getCandidate(String email) {
        User candidate = findUser(email);
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "Only candidates can search jobs.");
        }
        return candidate;
    }

    private User findUser(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "User not found."));
    }

    private Job getOwnedJob(Long jobId, Long adminId) {
        return jobRepository.findByIdAndCreatedById(jobId, adminId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found."));
    }

    private void validateSalary(JobRequest request) {
        if (request.getSalaryMin() != null
                && request.getSalaryMax() != null
                && request.getSalaryMax() < request.getSalaryMin()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Maximum salary cannot be less than minimum salary.");
        }
    }

    private void validateExpiry(JobRequest request) {
        if (request.getExpiresAt() != null
                && !request.getExpiresAt().isAfter(LocalDateTime.now())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Job expiration must be in the future.");
        }
    }

    private void copyRequest(JobRequest request, Job job) {
        job.setTitle(request.getTitle());
        job.setDescription(request.getDescription());
        job.setCompanyName(request.getCompanyName());
        job.setLocation(request.getLocation());
        job.setEmploymentType(request.getEmploymentType());
        job.setExperienceLevel(request.getExperienceLevel());
        job.setSalaryMin(request.getSalaryMin());
        job.setSalaryMax(request.getSalaryMax());
        job.setRequiredSkills(String.join(", ", request.getRequiredSkills()));
        job.setExpiresAt(request.getExpiresAt());
    }
}
