
package com.careerportal.app.service;

import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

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

    // Admin Dashboard
    public DashboardResponse getAdminDashboard() {

        DashboardResponse response = new DashboardResponse();

        response.setTotalUsers(userRepository.count());

        response.setTotalCandidates(
                userRepository.countByRole(Role.CANDIDATE));

        response.setTotalJobs(jobRepository.count());

        response.setPublishedJobs(
                jobRepository.countByStatus(JobStatus.PUBLISHED));

        response.setTotalApplications(
                applicationRepository.count());

        response.setPendingApplications(
                applicationRepository.countByStatus(
                        ApplicationStatus.APPLIED)
                + applicationRepository.countByStatus(
                        ApplicationStatus.UNDER_REVIEW));

        response.setShortlistedApplications(
                applicationRepository.countByStatus(
                        ApplicationStatus.SHORTLISTED));

        response.setAcceptedApplications(
                applicationRepository.countByStatus(
                        ApplicationStatus.ACCEPTED));

        response.setRejectedApplications(
                applicationRepository.countByStatus(
                        ApplicationStatus.REJECTED));

        return response;
    }

    // Candidate Dashboard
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

        return response;
    }

    private Double getLatestAtsScore(Long candidateId) {
        return analysisRepository
                .findAllByUser_IdOrderByAnalyzedAtDesc(candidateId)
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
