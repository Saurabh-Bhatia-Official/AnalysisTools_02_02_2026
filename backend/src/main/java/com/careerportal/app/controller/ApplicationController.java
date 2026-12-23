
package com.careerportal.app.controller;

import com.careerportal.app.dto.AdminApplicationResponse;
import com.careerportal.app.dto.ApplicationHistoryResponse;
import com.careerportal.app.dto.ApplicationResponse;
import com.careerportal.app.dto.ApplyRequest;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.service.ApplicationService;
import com.careerportal.app.service.JobMatchService;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

@RestController
@RequestMapping("/api/applications")
public class ApplicationController {

        private final ApplicationService applicationService;
        private final JobMatchService jobMatchService;

        public ApplicationController(
                                ApplicationService applicationService,
                                JobMatchService jobMatchService) {
                this.applicationService = applicationService;
                this.jobMatchService = jobMatchService;
        }

        @PostMapping("/jobs/{jobId}")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<ApplicationResponse> applyForJob(
                        @PathVariable Long jobId,
                                @Valid @RequestBody(required = false) ApplyRequest request,
                                Authentication authentication) throws IOException {

                Application application = applicationService.applyForJob(
                                        jobId,
                                        request == null ? null : request.resumeId(),
                                        request == null ? null : request.analysisId(),
                                        authentication.getName());

                return ResponseEntity
                                .status(HttpStatus.CREATED)
                                        .body(jobMatchService.toCandidateApplication(application));
        }

        @GetMapping("/my-applications")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<ApplicationResponse>> getMyApplications(
                                Authentication authentication) throws IOException {

                List<ApplicationResponse> response = new ArrayList<>();
                for (Application application : applicationService
                                        .getMyApplications(authentication.getName())) {
                                response.add(jobMatchService.toCandidateApplication(application));
                }
                return ResponseEntity.ok(response);
        }

        @GetMapping("/{applicationId}")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<ApplicationResponse> getMyApplicationById(
                        @PathVariable Long applicationId,
                                Authentication authentication) throws IOException {

                Application application = applicationService.getMyApplicationById(
                                        applicationId, authentication.getName());
                return ResponseEntity.ok(
                                        jobMatchService.toCandidateApplication(application));
        }

        @GetMapping("/{applicationId}/history")
        @PreAuthorize("hasAnyRole('CANDIDATE', 'ADMIN')")
        public ResponseEntity<List<ApplicationHistoryResponse>> getApplicationHistory(
                        @PathVariable Long applicationId,
                        Authentication authentication) {
                return ResponseEntity.ok(applicationService.getApplicationHistory(
                                applicationId, authentication.getName()));
        }

        @PatchMapping("/{applicationId}/withdraw")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<ApplicationResponse> withdrawApplication(
                        @PathVariable Long applicationId,
                        Authentication authentication) throws IOException {
                Application application = applicationService.withdrawApplication(
                                applicationId, authentication.getName());
                return ResponseEntity.ok(
                                jobMatchService.toCandidateApplication(application));
        }

        @GetMapping("/admin/received")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<List<AdminApplicationResponse>> getApplicationsForAdmin(
                                Authentication authentication) throws IOException {

                List<AdminApplicationResponse> response = new ArrayList<>();
                for (Application application : applicationService
                                        .getApplicationsForAdmin(authentication.getName())) {
                                response.add(jobMatchService.toAdminApplication(application));
                }
                return ResponseEntity.ok(response);
        }

        @PutMapping("/{applicationId}/status")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<AdminApplicationResponse> updateApplicationStatus(
                        @PathVariable Long applicationId,
                        @RequestParam ApplicationStatus status,
                        Authentication authentication) throws IOException {

                Application application = applicationService.updateApplicationStatus(
                                applicationId,
                                status,
                                authentication.getName());

                return ResponseEntity.ok(
                                jobMatchService.toAdminApplication(application));
        }
}
