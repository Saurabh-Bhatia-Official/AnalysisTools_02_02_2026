package com.careerportal.app.service;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.ApplicationStatusHistory;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.dto.ApplicationHistoryResponse;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.ApplicationStatusHistoryRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.time.LocalDateTime;

@Service
public class ApplicationService {

    private final ApplicationRepository applicationRepository;
    private final ApplicationStatusHistoryRepository historyRepository;
    private final JobRepository jobRepository;
    private final ResumeRepository resumeRepository;
    private final UserRepository userRepository;
    private final NotificationService notificationService;
    private final AIResumeAnalysisRepository analysisRepository;

    public ApplicationService(
            ApplicationRepository applicationRepository,
            ApplicationStatusHistoryRepository historyRepository,
            JobRepository jobRepository,
            ResumeRepository resumeRepository,
            UserRepository userRepository,
            NotificationService notificationService,
            AIResumeAnalysisRepository analysisRepository) {
        this.applicationRepository = applicationRepository;
        this.historyRepository = historyRepository;
        this.jobRepository = jobRepository;
        this.resumeRepository = resumeRepository;
        this.userRepository = userRepository;
        this.notificationService = notificationService;
        this.analysisRepository = analysisRepository;
    }

    @Transactional
    public Application applyForJob(Long jobId, Long resumeId, String email) {
        return applyForJob(jobId, resumeId, null, email);
    }

    @Transactional
    public Application applyForJob(Long jobId, Long resumeId, Long analysisId, String email) {
        User candidate = getCandidate(email);
        Job job = jobRepository.findById(jobId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found."));
        if (!job.isAvailableAt(LocalDateTime.now())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "You can apply only for published jobs.");
        }
        if (applicationRepository.existsByCandidateIdAndJobId(
                candidate.getId(), jobId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "You have already applied for this job.");
        }

        Resume resume = selectResume(candidate.getId(), resumeId);
        AIResumeAnalysisRecord analysis = null;
        if (analysisId != null) {
            analysis = analysisRepository.findByIdAndUser_Id(analysisId, candidate.getId())
                    .orElseThrow(() -> new ResponseStatusException(
                            HttpStatus.NOT_FOUND, "Resume analysis not found."));
            if (!resume.getId().equals(analysis.getResumeId())) {
                throw new ResponseStatusException(HttpStatus.CONFLICT,
                        "The selected analysis does not belong to the selected resume version.");
            }
            if (analysis.getJobId() != null && !jobId.equals(analysis.getJobId())) {
                throw new ResponseStatusException(HttpStatus.CONFLICT,
                        "The selected analysis was created for a different job.");
            }
        }
        Application application = new Application();
        application.setCandidate(candidate);
        application.setJob(job);
        application.setResumeId(resume.getId());
        application.setAnalysisId(analysis == null ? null : analysis.getId());
        application.setStatus(ApplicationStatus.APPLIED);
        Application saved;
        try {
            saved = applicationRepository.saveAndFlush(application);
        } catch (DataIntegrityViolationException exception) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "You have already applied for this job.");
        }
        recordStatusChange(saved, null, ApplicationStatus.APPLIED, candidate);
        return saved;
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

    @Transactional(readOnly = true)
    public List<ApplicationHistoryResponse> getApplicationHistory(
            Long applicationId, String email) {
        User actor = findUser(email);
        Application application = applicationRepository.findById(applicationId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Application not found."));

        boolean canView = switch (actor.getRole()) {
            case CANDIDATE -> application.getCandidate().getId().equals(actor.getId());
            case ADMIN -> application.getJob().getCreatedBy() != null
                    && application.getJob().getCreatedBy().getId().equals(actor.getId());
        };
        if (!canView) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Application not found.");
        }

        return historyRepository
                .findByApplication_IdOrderByChangedAtAscIdAsc(applicationId)
                .stream()
                .map(ApplicationHistoryResponse::from)
                .toList();
    }

    @Transactional
    public Application withdrawApplication(Long applicationId, String email) {
        User candidate = getCandidate(email);
        Application application = applicationRepository
                .findByIdAndCandidateIdForUpdate(applicationId, candidate.getId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Application not found."));

        if (application.getStatus() == ApplicationStatus.WITHDRAWN) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "This application has already been withdrawn.");
        }
        if (application.getStatus() == ApplicationStatus.ACCEPTED
                || application.getStatus() == ApplicationStatus.REJECTED) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Applications in a final status cannot be withdrawn.");
        }

        ApplicationStatus previousStatus = application.getStatus();
        application.setStatus(ApplicationStatus.WITHDRAWN);
        Application saved = applicationRepository.save(application);
        recordStatusChange(saved, previousStatus, ApplicationStatus.WITHDRAWN, candidate);
        return saved;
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

        if (newStatus == ApplicationStatus.WITHDRAWN) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Candidates withdraw their own applications.");
        }

        Application application = applicationRepository
                .findByIdForUpdate(applicationId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Application not found."));

        if (application.getJob().getCreatedBy() == null
                || !application.getJob().getCreatedBy().getId().equals(admin.getId())) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Application not found.");
        }

        if (application.getStatus() == ApplicationStatus.WITHDRAWN) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "A withdrawn application cannot be reopened.");
        }
        ApplicationStatus previousStatus = application.getStatus();
        if (previousStatus == newStatus) {
            return application;
        }
        application.setStatus(newStatus);
        Application saved = applicationRepository.save(application);
        recordStatusChange(saved, previousStatus, newStatus, admin);
        return saved;
    }

    private void recordStatusChange(
            Application application,
            ApplicationStatus previousStatus,
            ApplicationStatus newStatus,
            User actor) {
        ApplicationStatusHistory history = new ApplicationStatusHistory();
        history.setApplication(application);
        history.setPreviousStatus(previousStatus);
        history.setNewStatus(newStatus);
        history.setChangedBy(actor);
        history.setResumeVersionId(application.getResumeId());
        if (application.getResumeId() != null) {
            resumeRepository.findById(application.getResumeId())
                    .map(Resume::getUploadedAt)
                    .ifPresent(history::setResumeUploadedAt);
        }
        ApplicationStatusHistory saved = historyRepository.save(history);
        if (saved != null) {
            notificationService.applicationStatusChanged(application, saved);
        }
    }

    private Resume selectResume(Long candidateId, Long resumeId) {
        if (resumeId != null) {
            return resumeRepository.findByIdAndUserId(resumeId, candidateId)
                    .orElseThrow(() -> new ResponseStatusException(
                            HttpStatus.NOT_FOUND, "Resume not found."));
        }

        return resumeRepository.findFirstByUserIdAndDefaultResumeTrueOrderByUploadedAtDesc(candidateId)
                .or(() -> resumeRepository.findByUserIdOrderByUploadedAtDesc(candidateId)
                        .stream().findFirst())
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
