package com.careerportal.app.service;

import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.dto.DashboardActivityResponse;
import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.SavedJob;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
public class DashboardService {

    private final UserRepository userRepository;
    private final JobRepository jobRepository;
    private final ApplicationRepository applicationRepository;
    private final ResumeRepository resumeRepository;
    private final SavedJobRepository savedJobRepository;
    private final AIResumeAnalysisRepository analysisRepository;
    private final ObjectMapper objectMapper;

    public DashboardService(
            UserRepository userRepository,
            JobRepository jobRepository,
            ApplicationRepository applicationRepository,
            ResumeRepository resumeRepository,
            SavedJobRepository savedJobRepository,
            AIResumeAnalysisRepository analysisRepository,
            ObjectMapper objectMapper) {

        this.userRepository = userRepository;
        this.jobRepository = jobRepository;
        this.applicationRepository = applicationRepository;
        this.resumeRepository = resumeRepository;
        this.savedJobRepository = savedJobRepository;
        this.analysisRepository = analysisRepository;
        this.objectMapper = objectMapper;
    }

    // Admin Dashboard (all-time)
    @Transactional(readOnly = true)
    public DashboardResponse getAdminDashboard() {
        return getAdminDashboard(null, null);
    }

    // Admin Dashboard with optional date-range filter
    @Transactional(readOnly = true)
    public DashboardResponse getAdminDashboard(LocalDate from, LocalDate to) {
        if (from != null && to != null && from.isAfter(to)) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "The start date cannot be after the end date.");
        }

        DashboardResponse response = new DashboardResponse();
        response.setFilterFrom(from);
        response.setFilterTo(to);

        boolean filtered = from != null || to != null;
        LocalDateTime start = from != null
                ? from.atStartOfDay()
                : LocalDateTime.of(2000, 1, 1, 0, 0);
        LocalDateTime end = to != null
                ? to.atTime(LocalTime.MAX)
                : LocalDateTime.of(2999, 12, 31, 23, 59, 59);

        if (!filtered) {
            response.setTotalUsers(userRepository.count());
            response.setActiveUsers(userRepository.countByAccountStatus(AccountStatus.ACTIVE));
            response.setSuspendedUsers(userRepository.countByAccountStatus(AccountStatus.SUSPENDED));
            response.setTotalCandidates(userRepository.countByRole(Role.CANDIDATE));
            response.setTotalAdmins(userRepository.countByRole(Role.ADMIN));
            response.setTotalRecruiters(jobRepository.countDistinctRecruiters());
            response.setTotalCompanies(jobRepository.countDistinctCompanies());

            response.setTotalJobs(jobRepository.count());
            response.setDraftJobs(jobRepository.countByStatus(JobStatus.DRAFT));
            response.setPublishedJobs(jobRepository.countByStatus(JobStatus.PUBLISHED));
            response.setPausedJobs(jobRepository.countByStatus(JobStatus.PAUSED));
            response.setClosedJobs(jobRepository.countByStatus(JobStatus.CLOSED));
            response.setActiveJobs(jobRepository.countActiveJobs(LocalDateTime.now()));
            response.setApprovedJobs(jobRepository.countByModerationStatus(JobModerationStatus.APPROVED));
            response.setRejectedJobs(jobRepository.countByModerationStatus(JobModerationStatus.REJECTED));
            response.setDeactivatedJobs(jobRepository.countByModerationStatus(JobModerationStatus.DEACTIVATED));
            response.setSuspendedJobs(jobRepository.countByModerationStatus(JobModerationStatus.SUSPENDED));

            response.setTotalApplications(applicationRepository.count());
            response.setPendingApplications(
                    applicationRepository.countByStatus(ApplicationStatus.APPLIED)
                    + applicationRepository.countByStatus(ApplicationStatus.UNDER_REVIEW));
            response.setShortlistedApplications(
                    applicationRepository.countByStatus(ApplicationStatus.SHORTLISTED));
            response.setAcceptedApplications(
                    applicationRepository.countByStatus(ApplicationStatus.ACCEPTED));
            response.setRejectedApplications(
                    applicationRepository.countByStatus(ApplicationStatus.REJECTED));
            response.setWithdrawnApplications(
                    applicationRepository.countByStatus(ApplicationStatus.WITHDRAWN));

            response.setTotalAnalyses(analysisRepository.count());
            response.setAiAssistedApplications(applicationRepository.countByAnalysisIdIsNotNull());
            response.setDirectApplications(applicationRepository.countByAnalysisIdIsNull());
        } else {
            response.setTotalUsers(userRepository.countByCreatedAtBetween(start, end));
            response.setActiveUsers(userRepository.countByAccountStatusAndCreatedAtBetween(
                    AccountStatus.ACTIVE, start, end));
            response.setSuspendedUsers(userRepository.countByAccountStatusAndCreatedAtBetween(
                    AccountStatus.SUSPENDED, start, end));
            response.setTotalCandidates(userRepository.countByRoleAndCreatedAtBetween(
                    Role.CANDIDATE, start, end));
            response.setTotalAdmins(userRepository.countByRoleAndCreatedAtBetween(
                    Role.ADMIN, start, end));
            response.setTotalRecruiters(jobRepository.countDistinctRecruitersBetween(start, end));
            response.setTotalCompanies(jobRepository.countDistinctCompaniesBetween(start, end));

            response.setTotalJobs(jobRepository.countByCreatedAtBetween(start, end));
            response.setDraftJobs(jobRepository.countByStatusAndCreatedAtBetween(
                    JobStatus.DRAFT, start, end));
            response.setPublishedJobs(jobRepository.countByStatusAndCreatedAtBetween(
                    JobStatus.PUBLISHED, start, end));
            response.setPausedJobs(jobRepository.countByStatusAndCreatedAtBetween(
                    JobStatus.PAUSED, start, end));
            response.setClosedJobs(jobRepository.countByStatusAndCreatedAtBetween(
                    JobStatus.CLOSED, start, end));
            response.setActiveJobs(response.getPublishedJobs());
            response.setApprovedJobs(jobRepository.countByModerationStatusAndCreatedAtBetween(
                    JobModerationStatus.APPROVED, start, end));
            response.setRejectedJobs(jobRepository.countByModerationStatusAndCreatedAtBetween(
                    JobModerationStatus.REJECTED, start, end));
            response.setDeactivatedJobs(jobRepository.countByModerationStatusAndCreatedAtBetween(
                    JobModerationStatus.DEACTIVATED, start, end));
            response.setSuspendedJobs(jobRepository.countByModerationStatusAndCreatedAtBetween(
                    JobModerationStatus.SUSPENDED, start, end));

            response.setTotalApplications(applicationRepository.countByAppliedAtBetween(start, end));
            response.setPendingApplications(
                    applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.APPLIED, start, end)
                    + applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.UNDER_REVIEW, start, end));
            response.setShortlistedApplications(
                    applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.SHORTLISTED, start, end));
            response.setAcceptedApplications(
                    applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.ACCEPTED, start, end));
            response.setRejectedApplications(
                    applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.REJECTED, start, end));
            response.setWithdrawnApplications(
                    applicationRepository.countByStatusAndAppliedAtBetween(
                            ApplicationStatus.WITHDRAWN, start, end));

            response.setTotalAnalyses(analysisRepository.countByAnalyzedAtBetween(start, end));
            response.setAiAssistedApplications(
                    applicationRepository.countByAnalysisIdIsNotNullAndAppliedAtBetween(start, end));
            response.setDirectApplications(
                    applicationRepository.countByAnalysisIdIsNullAndAppliedAtBetween(start, end));
        }

        response.setAiAnalysisAdoptionRate(response.getTotalApplications() == 0 ? 0
                : response.getAiAssistedApplications() * 100.0 / response.getTotalApplications());

        return response;
    }

    // Candidate Dashboard
    @Transactional(readOnly = true)
    public DashboardResponse getCandidateDashboard(String email) {

        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Candidate not found"));

        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can access this dashboard");
        }

        Long candidateId = candidate.getId();

        DashboardResponse response = new DashboardResponse();

        response.setTotalApplications(
                applicationRepository.countByCandidateId(candidateId));
        response.setAppliedJobs(response.getTotalApplications());
        response.setTotalResumes(resumeRepository.countByUserId(candidateId));
        response.setSavedJobs(savedJobRepository.countByCandidateId(candidateId));
        response.setTotalAnalyses(analysisRepository.countByUser_Id(candidateId));
        response.setLatestAtsScore(getLatestAtsScore(candidateId));

        response.setPendingApplications(
                applicationRepository.countByCandidateIdAndStatus(
                        candidateId, ApplicationStatus.APPLIED)
                + applicationRepository.countByCandidateIdAndStatus(
                        candidateId, ApplicationStatus.UNDER_REVIEW));

        response.setShortlistedApplications(
                applicationRepository.countByCandidateIdAndStatus(
                        candidateId, ApplicationStatus.SHORTLISTED));

        response.setAcceptedApplications(
                applicationRepository.countByCandidateIdAndStatus(
                        candidateId, ApplicationStatus.ACCEPTED));

        response.setRejectedApplications(
                applicationRepository.countByCandidateIdAndStatus(
                        candidateId, ApplicationStatus.REJECTED));

        response.setWithdrawnApplications(applicationRepository.countByCandidateIdAndStatus(
                candidateId, ApplicationStatus.WITHDRAWN));
        response.setRecentActivity(recentActivity(candidateId));

        return response;
    }

    private List<DashboardActivityResponse> recentActivity(Long candidateId) {
        List<DashboardActivityResponse> activity = new ArrayList<>();
        for (Application application : applicationRepository
                .findTop10ByCandidateIdOrderByAppliedAtDesc(candidateId)) {
            activity.add(new DashboardActivityResponse("APPLICATION", application.getId(),
                    application.getJob().getTitle(), "Application " + application.getStatus().name(),
                    application.getAppliedAt(), null));
        }
        for (AIResumeAnalysisRecord analysis : analysisRepository
                .findTop5ByUser_IdOrderByAnalyzedAtDesc(candidateId)) {
            activity.add(new DashboardActivityResponse("ANALYSIS", analysis.getId(),
                    analysis.getResumeFileName(), "Resume analysis with " + analysis.getProvider(),
                    analysis.getAnalyzedAt(), readAtsScore(analysis)));
        }
        for (SavedJob savedJob : savedJobRepository
                .findTop5ByCandidateIdOrderBySavedAtDesc(candidateId)) {
            activity.add(new DashboardActivityResponse("SAVED_JOB", savedJob.getJob().getId(),
                    savedJob.getJob().getTitle(), "Saved job at " + savedJob.getJob().getCompanyName(),
                    savedJob.getSavedAt(), null));
        }
        return activity.stream()
                .sorted(Comparator.comparing(DashboardActivityResponse::occurredAt,
                        Comparator.nullsLast(Comparator.reverseOrder())))
                .limit(12).toList();
    }

    private Double getLatestAtsScore(Long candidateId) {
        return analysisRepository
                .findTop5ByUser_IdOrderByAnalyzedAtDesc(candidateId)
                .stream()
                .findFirst()
                .map(this::readAtsScore)
                .orElse(null);
    }

    private Double readAtsScore(AIResumeAnalysisRecord analysis) {
        try {
            JsonNode score = objectMapper.readTree(analysis.getResult())
                    .get("atsScore");
            if (score == null || !score.isNumber()
                    || !Double.isFinite(score.doubleValue())
                    || score.doubleValue() < 0
                    || score.doubleValue() > 100) {
                throw new ResponseStatusException(
                        HttpStatus.INTERNAL_SERVER_ERROR,
                        "Stored AI analysis score is invalid.");
            }
            return score.doubleValue();
        } catch (JsonProcessingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Stored AI analysis result is invalid.",
                    exception);
        }
    }
}
