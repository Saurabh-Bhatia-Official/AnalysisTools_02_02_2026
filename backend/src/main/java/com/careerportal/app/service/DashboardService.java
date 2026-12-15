
package com.careerportal.app.service;

import com.careerportal.app.dto.DashboardResponse;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class DashboardService {

    private final UserRepository userRepository;
    private final JobRepository jobRepository;
    private final ApplicationRepository applicationRepository;

    public DashboardService(
            UserRepository userRepository,
            JobRepository jobRepository,
            ApplicationRepository applicationRepository) {

        this.userRepository = userRepository;
        this.jobRepository = jobRepository;
        this.applicationRepository = applicationRepository;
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
}
