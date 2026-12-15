
package com.careerportal.app.service;

import com.careerportal.app.model.*;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class ApplicationService {

        private final ApplicationRepository applicationRepository;
        private final JobRepository jobRepository;
        private final UserRepository userRepository;

        public ApplicationService(
                        ApplicationRepository applicationRepository,
                        JobRepository jobRepository,
                        UserRepository userRepository) {

                this.applicationRepository = applicationRepository;
                this.jobRepository = jobRepository;
                this.userRepository = userRepository;
        }

        // Candidate applies for a published job
        @Transactional
        public Application applyForJob(Long jobId, String email) {

                User candidate = userRepository.findByEmail(email)
                                .orElseThrow(() -> new RuntimeException("User not found"));

                if (candidate.getRole() != Role.CANDIDATE) {
                        throw new RuntimeException(
                                        "Only candidates can apply for jobs");
                }

                Job job = jobRepository.findById(jobId)
                                .orElseThrow(() -> new RuntimeException("Job not found"));

                if (job.getStatus() != JobStatus.PUBLISHED) {
                        throw new RuntimeException(
                                        "You can apply only for published jobs");
                }

                boolean alreadyApplied = applicationRepository.existsByCandidateIdAndJobId(
                                candidate.getId(), jobId);

                if (alreadyApplied) {
                        throw new RuntimeException(
                                        "You have already applied for this job");
                }

                Application application = new Application();
                application.setCandidate(candidate);
                application.setJob(job);
                application.setStatus(ApplicationStatus.APPLIED);

                return applicationRepository.save(application);
        }

        // Candidate views their applications
        public List<Application> getMyApplications(String email) {

                User candidate = userRepository.findByEmail(email)
                                .orElseThrow(() -> new RuntimeException("User not found"));

                if (candidate.getRole() != Role.CANDIDATE) {
                        throw new RuntimeException(
                                        "Only candidates can view their applications");
                }

                return applicationRepository.findByCandidateId(
                                candidate.getId());
        }

        // Candidate views a particular application
        public Application getMyApplicationById(
                        Long applicationId, String email) {

                User candidate = userRepository.findByEmail(email)
                                .orElseThrow(() -> new RuntimeException("User not found"));

                if (candidate.getRole() != Role.CANDIDATE) {
                        throw new RuntimeException(
                                        "Only candidates can view their applications");
                }

                return applicationRepository.findByIdAndCandidateId(
                                applicationId, candidate.getId())
                                .orElseThrow(() -> new RuntimeException(
                                                "Application not found"));
        }

        // ADMIN views applications for their jobs
        public List<Application> getApplicationsForAdmin(String email) {

                User admin = userRepository.findByEmail(email)
                                .orElseThrow(() -> new RuntimeException("Admin not found"));

                if (admin.getRole() != Role.ADMIN) {
                        throw new RuntimeException(
                                        "Only ADMIN can view received applications");
                }

                return applicationRepository.findByJobCreatedById(
                                admin.getId());
        }

        // ADMIN updates application status
        @Transactional
        public Application updateApplicationStatus(
                        Long applicationId,
                        ApplicationStatus newStatus,
                        String email) {

                User admin = userRepository.findByEmail(email)
                                .orElseThrow(() -> new RuntimeException("Admin not found"));

                if (admin.getRole() != Role.ADMIN) {
                        throw new RuntimeException(
                                        "Only ADMIN can update application status");
                }

                Application application = applicationRepository
                                .findById(applicationId)
                                .orElseThrow(() -> new RuntimeException("Application not found"));

                // Verify that this job belongs to the logged-in ADMIN
                if (!application.getJob().getCreatedBy()
                                .getId().equals(admin.getId())) {

                        throw new RuntimeException(
                                        "You are not authorized to update this application");
                }

                if (newStatus == null) {
                        throw new IllegalArgumentException(
                                        "Application status is required");
                }

                application.setStatus(newStatus);

                return applicationRepository.save(application);
        }

}
