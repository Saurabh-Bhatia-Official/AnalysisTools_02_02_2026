
package com.careerportal.app.service;

import com.careerportal.app.dto.JobRequest;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class JobService {

    private final JobRepository jobRepository;
    private final UserRepository userRepository;

    public JobService(
            JobRepository jobRepository,
            UserRepository userRepository) {
        this.jobRepository = jobRepository;
        this.userRepository = userRepository;
    }

    private User getAdmin(String email) {
        User admin = userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new RuntimeException("Admin not found"));

        if (admin.getRole() != Role.ADMIN) {
            throw new RuntimeException(
                    "Only ADMIN can perform this action");
        }

        return admin;
    }

    private Job getOwnedJob(Long jobId, Long adminId) {
        return jobRepository.findByIdAndCreatedById(jobId, adminId)
                .orElseThrow(() ->
                        new RuntimeException(
                                "Job not found or unauthorized access"));
    }

    private void validateSalary(JobRequest request) {
        if (request.getSalaryMin() != null &&
                request.getSalaryMax() != null &&
                request.getSalaryMax() < request.getSalaryMin()) {

            throw new IllegalArgumentException(
                    "Maximum salary cannot be less than minimum salary");
        }
    }

    @Transactional
    public Job createJob(JobRequest request, String email) {
        User admin = getAdmin(email);
        validateSalary(request);

        Job job = new Job();
        job.setTitle(request.getTitle());
        job.setDescription(request.getDescription());
        job.setCompanyName(request.getCompanyName());
        job.setLocation(request.getLocation());
        job.setEmploymentType(request.getEmploymentType());
        job.setExperienceLevel(request.getExperienceLevel());
        job.setSalaryMin(request.getSalaryMin());
        job.setSalaryMax(request.getSalaryMax());
        job.setRequiredSkills(request.getRequiredSkills());
        job.setCreatedBy(admin);
        job.setStatus(JobStatus.DRAFT);

        return jobRepository.save(job);
    }

    @Transactional
    public Job publishJob(Long jobId, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() == JobStatus.CLOSED) {
            throw new IllegalStateException(
                    "Closed job cannot be published again");
        }

        job.setStatus(JobStatus.PUBLISHED);
        return jobRepository.save(job);
    }

    public List<Job> getPublishedJobs() {
        return jobRepository.findByStatus(JobStatus.PUBLISHED);
    }

    public List<Job> getMyJobs(String email) {
        User admin = getAdmin(email);
        return jobRepository.findByCreatedById(admin.getId());
    }

    public Job getJobById(Long jobId, String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new RuntimeException("User not found"));

        Job job = jobRepository.findById(jobId)
                .orElseThrow(() ->
                        new RuntimeException("Job not found"));

        if (user.getRole() == Role.ADMIN) {
            return getOwnedJob(jobId, user.getId());
        } else if (user.getRole() == Role.CANDIDATE) {
            if (job.getStatus() != JobStatus.PUBLISHED) {
                throw new RuntimeException("Job is not available");
            }
            return job;
        }

        throw new RuntimeException("Access denied");
    }

    // Candidate searches and filters published jobs
    public List<Job> searchJobs(
            String keyword,
            String location,
            String employmentType,
            String experienceLevel,
            String email) {

        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new RuntimeException("User not found"));

        if (candidate.getRole() != Role.CANDIDATE) {
            throw new RuntimeException(
                    "Only candidates can search jobs");
        }

        return jobRepository.searchPublishedJobs(
                JobStatus.PUBLISHED,
                keyword,
                location,
                employmentType,
                experienceLevel
        );
    }

    @Transactional
    public Job updateJob(
            Long jobId, JobRequest request, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() == JobStatus.CLOSED) {
            throw new IllegalStateException(
                    "Closed job cannot be updated");
        }

        validateSalary(request);

        job.setTitle(request.getTitle());
        job.setDescription(request.getDescription());
        job.setCompanyName(request.getCompanyName());
        job.setLocation(request.getLocation());
        job.setEmploymentType(request.getEmploymentType());
        job.setExperienceLevel(request.getExperienceLevel());
        job.setSalaryMin(request.getSalaryMin());
        job.setSalaryMax(request.getSalaryMax());
        job.setRequiredSkills(request.getRequiredSkills());

        return jobRepository.save(job);
    }

    @Transactional
    public Job closeJob(Long jobId, String email) {
        User admin = getAdmin(email);
        Job job = getOwnedJob(jobId, admin.getId());

        if (job.getStatus() != JobStatus.PUBLISHED) {
            throw new IllegalStateException(
                    "Only published jobs can be closed");
        }

        job.setStatus(JobStatus.CLOSED);
        return jobRepository.save(job);
    }
}
