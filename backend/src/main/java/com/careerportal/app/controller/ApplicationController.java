
package com.careerportal.app.controller;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.service.ApplicationService;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/applications")
public class ApplicationController {

        private final ApplicationService applicationService;

        public ApplicationController(
                        ApplicationService applicationService) {
                this.applicationService = applicationService;
        }

        // Candidate applies for a job
        @PostMapping("/jobs/{jobId}")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<Application> applyForJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                Application application = applicationService.applyForJob(
                                jobId, authentication.getName());

                return ResponseEntity
                                .status(HttpStatus.CREATED)
                                .body(application);
        }

        // Candidate views all their applications
        @GetMapping("/my-applications")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<Application>> getMyApplications(
                        Authentication authentication) {

                return ResponseEntity.ok(
                                applicationService.getMyApplications(
                                                authentication.getName()));
        }

        // Candidate views one application
        @GetMapping("/{applicationId}")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<Application> getMyApplicationById(
                        @PathVariable Long applicationId,
                        Authentication authentication) {

                return ResponseEntity.ok(
                                applicationService.getMyApplicationById(
                                                applicationId, authentication.getName()));
        }

        // ADMIN views applications received for their jobs
        @GetMapping("/admin/received")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<List<Application>> getApplicationsForAdmin(
                        Authentication authentication) {

                return ResponseEntity.ok(
                                applicationService.getApplicationsForAdmin(
                                                authentication.getName()));
        }

        // ADMIN updates application status
        @PutMapping("/{applicationId}/status")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<Application> updateApplicationStatus(
                        @PathVariable Long applicationId,
                        @RequestParam ApplicationStatus status,
                        Authentication authentication) {

                System.out.println("Controller reached: updateApplicationStatus");

                Application application = applicationService.updateApplicationStatus(
                                applicationId,
                                status,
                                authentication.getName());

                return ResponseEntity.ok(application);
        }
}
