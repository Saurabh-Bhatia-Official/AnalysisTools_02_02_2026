package com.careerportal.app.service;

import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.model.InterviewEvaluation;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.ai.repository.InterviewEvaluationRepository;
import com.careerportal.app.dto.ApplicationResponse;
import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.ProgressSnapshotResponse;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.CandidateProfileDetails;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.CandidateProfileDetailsRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

@Service
public class ProgressTrackingService {

    private static final DateTimeFormatter MONTH_LABEL =
            DateTimeFormatter.ofPattern("MMM yyyy");

    private final UserRepository userRepository;
    private final ResumeRepository resumeRepository;
    private final ApplicationRepository applicationRepository;
    private final CandidateProfileDetailsRepository profileDetailsRepository;
    private final AIResumeAnalysisRepository analysisRepository;
    private final InterviewEvaluationRepository interviewEvaluationRepository;
    private final JobMatchService jobMatchService;
    private final ObjectMapper objectMapper;

    public ProgressTrackingService(
            UserRepository userRepository,
            ResumeRepository resumeRepository,
            ApplicationRepository applicationRepository,
            CandidateProfileDetailsRepository profileDetailsRepository,
            AIResumeAnalysisRepository analysisRepository,
            InterviewEvaluationRepository interviewEvaluationRepository,
            JobMatchService jobMatchService,
            ObjectMapper objectMapper) {
        this.userRepository = userRepository;
        this.resumeRepository = resumeRepository;
        this.applicationRepository = applicationRepository;
        this.profileDetailsRepository = profileDetailsRepository;
        this.analysisRepository = analysisRepository;
        this.interviewEvaluationRepository = interviewEvaluationRepository;
        this.jobMatchService = jobMatchService;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public ProgressSnapshotResponse getProgress(String email) throws IOException {
        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Candidate not found."));
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can access progress tracking.");
        }

        Long candidateId = candidate.getId();
        List<AIResumeAnalysisRecord> analyses = analysisRepository
                .findAllByUser_IdOrderByAnalyzedAtDesc(candidateId);
        List<InterviewEvaluation> interviewEvaluations =
                interviewEvaluationRepository
                        .findAllByUser_IdOrderBySubmittedAtDesc(candidateId);
        List<Application> applications = new ArrayList<>(
                applicationRepository.findByCandidateId(candidateId));
        applications.sort(Comparator.comparing(
                Application::getAppliedAt,
                Comparator.nullsLast(Comparator.reverseOrder())));
        int resumeCount = resumeRepository
                .findByUserIdOrderByUploadedAtDesc(candidateId)
                .size();
        CandidateProfileData profileData = profileDetailsRepository
                .findByUserId(candidateId)
                .map(this::readProfileData)
                .orElseGet(CandidateProfileData::empty);

        List<ProgressSnapshotResponse.AnalysisHistoryPoint> analysisHistory =
                analyses.stream()
                        .map(analysis ->
                                new ProgressSnapshotResponse.AnalysisHistoryPoint(
                                        analysis.getId(),
                                        analysis.getResumeFileName(),
                                        readAtsScore(analysis),
                                        analysis.getAnalyzedAt()))
                        .toList();

        List<ProgressSnapshotResponse.ApplicationHistoryItem> applicationHistory =
                applications.stream()
                        .map(application ->
                                new ProgressSnapshotResponse.ApplicationHistoryItem(
                                        application.getId(),
                                        application.getJob().getTitle(),
                                        application.getJob().getCompanyName(),
                                        application.getStatus().name(),
                                        application.getAppliedAt()))
                        .toList();

        List<ProgressSnapshotResponse.JobMatchingHistoryPoint> matchingHistory =
                new ArrayList<>();
        for (Application application : applications) {
            ApplicationResponse matchingApplication =
                    jobMatchService.toCandidateApplication(application);
            matchingHistory.add(
                    new ProgressSnapshotResponse.JobMatchingHistoryPoint(
                            application.getId(),
                            matchingApplication.job().title(),
                            matchingApplication.job().companyName(),
                            matchingApplication.job().matchPercentage(),
                            application.getAppliedAt()));
        }

        return new ProgressSnapshotResponse(
                analysisHistory,
                matchingHistory,
                applicationHistory,
                buildMonthlyMetrics(
                        analysisHistory,
                        applicationHistory,
                        interviewEvaluations),
                buildMilestones(
                        profileData,
                        resumeCount,
                        analyses.size(),
                        applications));
    }

    private CandidateProfileData readProfileData(
            CandidateProfileDetails details) {
        try {
            return objectMapper.readValue(
                    details.getProfileData(), CandidateProfileData.class);
        } catch (JsonProcessingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Stored candidate profile data is invalid.",
                    exception);
        }
    }

    private double readAtsScore(AIResumeAnalysisRecord analysis) {
        try {
            JsonNode result = objectMapper.readTree(analysis.getResult());
            JsonNode score = result == null ? null : result.get("atsScore");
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

    private List<ProgressSnapshotResponse.MonthlyProgressPoint>
            buildMonthlyMetrics(
                    List<ProgressSnapshotResponse.AnalysisHistoryPoint> analyses,
                    List<ProgressSnapshotResponse.ApplicationHistoryItem> applications,
                    List<InterviewEvaluation> interviewEvaluations) {
        Map<YearMonth, MonthlyMetrics> metrics = new TreeMap<>();
        for (ProgressSnapshotResponse.AnalysisHistoryPoint analysis : analyses) {
            if (analysis.analyzedAt() != null) {
                metrics.computeIfAbsent(
                        YearMonth.from(analysis.analyzedAt()),
                        ignored -> new MonthlyMetrics())
                        .addAnalysis(analysis.atsScore());
            }
        }
        for (ProgressSnapshotResponse.ApplicationHistoryItem application
                : applications) {
            if (application.appliedAt() != null) {
                metrics.computeIfAbsent(
                        YearMonth.from(application.appliedAt()),
                        ignored -> new MonthlyMetrics())
                        .addApplication();
            }
        }
        for (InterviewEvaluation evaluation : interviewEvaluations) {
            if (evaluation.getSubmittedAt() != null) {
                metrics.computeIfAbsent(
                        YearMonth.from(evaluation.getSubmittedAt()),
                        ignored -> new MonthlyMetrics())
                        .addInterview();
            }
        }
        return metrics.entrySet().stream()
                .map(entry ->
                        new ProgressSnapshotResponse.MonthlyProgressPoint(
                                entry.getKey().format(MONTH_LABEL),
                                entry.getValue().averageAtsScore(),
                                entry.getValue().applicationsCount,
                                entry.getValue().interviewsCount))
                .toList();
    }

    private List<ProgressSnapshotResponse.CareerMilestone> buildMilestones(
            CandidateProfileData profile,
            int resumeCount,
            int analysisCount,
            List<Application> applications) {
        int completedProfileSections = 0;
        if (hasText(profile.headline())) {
            completedProfileSections++;
        }
        if (hasText(profile.location())) {
            completedProfileSections++;
        }
        if (!profile.skills().isEmpty()) {
            completedProfileSections++;
        }
        if (!profile.experiences().isEmpty()) {
            completedProfileSections++;
        }
        if (!profile.education().isEmpty()) {
            completedProfileSections++;
        }
        if (!profile.jobPreferences().targetRoles().isEmpty()) {
            completedProfileSections++;
        }

        long shortlisted = applications.stream()
                .filter(application -> application.getStatus()
                        == ApplicationStatus.SHORTLISTED)
                .count();
        int applicationCount = applications.size();
        return List.of(
                new ProgressSnapshotResponse.CareerMilestone(
                        "Complete your career profile",
                        completedProfileSections / 6.0,
                        completedProfileSections + " of 6 profile sections complete."),
                new ProgressSnapshotResponse.CareerMilestone(
                        "Upload your first resume",
                        resumeCount > 0 ? 1 : 0,
                        resumeCount + " resume(s) uploaded."),
                new ProgressSnapshotResponse.CareerMilestone(
                        "Complete your first AI analysis",
                        analysisCount > 0 ? 1 : 0,
                        analysisCount + " resume analysis(es) completed."),
                new ProgressSnapshotResponse.CareerMilestone(
                        "Submit 5 job applications",
                        Math.min(applicationCount / 5.0, 1),
                        applicationCount + " of 5 applications submitted."),
                new ProgressSnapshotResponse.CareerMilestone(
                        "Get shortlisted",
                        shortlisted > 0 ? 1 : 0,
                        shortlisted + " application(s) shortlisted."));
    }

    private boolean hasText(String value) {
        return value != null && !value.isBlank();
    }

    private static final class MonthlyMetrics {
        private double atsTotal;
        private int analysisCount;
        private int applicationsCount;
        private int interviewsCount;

        private void addAnalysis(double atsScore) {
            atsTotal += atsScore;
            analysisCount++;
        }

        private void addApplication() {
            applicationsCount++;
        }

        private void addInterview() {
            interviewsCount++;
        }

        private Double averageAtsScore() {
            return analysisCount == 0 ? null : atsTotal / analysisCount;
        }
    }
}
