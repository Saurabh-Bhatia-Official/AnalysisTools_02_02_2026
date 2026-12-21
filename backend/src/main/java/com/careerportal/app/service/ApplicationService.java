package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@Service
public class ApplicationService {

    private final ApplicationRepository applicationRepository;
    private final JobRepository jobRepository;
    private final ResumeRepository resumeRepository;
    private final UserRepository userRepository;

    public ApplicationService(
            ApplicationRepository applicationRepository,
            JobRepository jobRepository,
            ResumeRepository resumeRepository,
            UserRepository userRepository) {
        this.applicationRepository = applicationRepository;
        this.jobRepository = jobRepository;
        this.resumeRepository = resumeRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public Application applyForJob(Long jobId, Long resumeId, String email) {
        User candidate = getCandidate(email);
        Job job = jobRepository.findById(jobId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found."));
        if (job.getStatus() != JobStatus.PUBLISHED) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "You can apply only for published jobs.");
        }
        if (applicationRepository.existsByCandidateIdAndJobId(
                candidate.getId(), jobId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "You have already applied for this job.");
        }

        Resume resume = selectResume(candidate.getId(), resumeId);
        Application application = new Application();
        application.setCandidate(candidate);
        application.setJob(job);
        application.setResumeId(resume.getId());
        application.setStatus(ApplicationStatus.APPLIED);
        return applicationRepository.save(application);
    }

    public List<Application> getMyApplications(String email) {
        User candidate = getCandidate(email);
        return applicationRepository.findByCandidateId(candidate.getId());
    }

    public Application getMyApplicationById(Long applicationId, String email) {
        User candidate = getCandidate(email);
        return applicationRepository.findByIdAndCandidateId(
                        applicationId, candidate.getId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Application not found."));
    }

    public List<Application> getApplicationsForAdmin(String email) {
        User admin = getAdmin(email);
        return applicationRepository.findByJobCreatedById(admin.getId());
    }

    @Transactional
    public Application updateApplicationStatus(
            Long applicationId,
            ApplicationStatus newStatus,
            String email) {
        User admin = getAdmin(email);
        if (newStatus == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Application status is required.");
        }

        Application application = applicationRepository
                .findById(applicationId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Application not found."));

        if (application.getJob().getCreatedBy() == null
                || !application.getJob().getCreatedBy().getId().equals(admin.getId())) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Application not found.");
        }

        application.setStatus(newStatus);
        return applicationRepository.save(application);
    }

    private Resume selectResume(Long candidateId, Long resumeId) {
        if (resumeId != null) {
            return resumeRepository.findByIdAndUserId(resumeId, candidateId)
                    .orElseThrow(() -> new ResponseStatusException(
                            HttpStatus.NOT_FOUND, "Resume not found."));
        }

        return resumeRepository.findByUserIdOrderByUploadedAtDesc(candidateId)
                .stream()
                .findFirst()
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Upload a resume before applying for a job."));
    }

    private User getCandidate(String email) {
        User candidate = findUser(email);
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can access applications.");
        }
        return candidate;
    }

    private User getAdmin(String email) {
        User admin = findUser(email);
        if (admin.getRole() != Role.ADMIN) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "Only ADMIN can perform this action.");
        }
        return admin;
    }

    private User findUser(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "User not found."));
    }
}
