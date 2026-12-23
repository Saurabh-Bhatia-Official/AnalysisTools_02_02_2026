
package com.careerportal.app.controller;

import com.careerportal.app.dto.JobRequest;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.JobLifecycleRequest;
import com.careerportal.app.service.JobService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;
import java.util.List;

@RestController
@RequestMapping("/api/jobs")
public class JobController {

        private final JobService jobService;

        public JobController(JobService jobService) {
                this.jobService = jobService;
        }

        // Create a new job - ADMIN only
        @PostMapping
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<JobResponse> createJob(
                        @Valid @RequestBody JobRequest request,
                        Authentication authentication) {

                JobResponse job = jobService.createJob(
                                request,
                                authentication.getName());

                return ResponseEntity.status(HttpStatus.CREATED).body(job);
        }

        @PutMapping("/{jobId}/publish")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<JobResponse> publishJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                JobResponse job = jobService.publishJob(
                                jobId,
                                authentication.getName());

                return ResponseEntity.ok(job);
        }

        @GetMapping("/published")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<JobResponse>> getPublishedJobs(
                        @RequestParam(required = false) Long resumeId,
                        Authentication authentication) throws java.io.IOException {
                return ResponseEntity.ok(
                                jobService.getPublishedJobs(
                                                authentication.getName(), resumeId));
        }

        @GetMapping("/saved")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<JobResponse>> getSavedJobs(
                        @RequestParam(required = false) Long resumeId,
                        Authentication authentication) throws IOException {
                return ResponseEntity.ok(
                                jobService.getSavedJobs(
                                                authentication.getName(), resumeId));
        }

        @PostMapping("/{jobId}/save")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<JobResponse> saveJob(
                        @PathVariable Long jobId,
                        Authentication authentication) throws IOException {
                return ResponseEntity.ok(
                                jobService.saveJob(jobId, authentication.getName()));
        }

        @DeleteMapping("/{jobId}/save")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<Void> unsaveJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {
                jobService.unsaveJob(jobId, authentication.getName());
                return ResponseEntity.noContent().build();
        }

        // ADMIN: Get all jobs created by logged-in ADMIN
        @GetMapping("/my-jobs")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<List<JobResponse>> getMyJobs(
                        Authentication authentication) {

                return ResponseEntity.ok(
                                jobService.getMyJobs(authentication.getName()));
        }

        @GetMapping("/{jobId}")
        @PreAuthorize("hasAnyRole('ADMIN', 'CANDIDATE')")
        public ResponseEntity<JobResponse> getJobById(
                        @PathVariable Long jobId,
                                @RequestParam(required = false) Long resumeId,
                                Authentication authentication) throws IOException {

                return ResponseEntity.ok(
                                jobService.getJobById(
                                                        jobId,
                                                        authentication.getName(),
                                                        resumeId));
        }

        @PutMapping("/{jobId}")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<JobResponse> updateJob(
                        @PathVariable Long jobId,
                        @Valid @RequestBody JobRequest request,
                        Authentication authentication) {

                JobResponse updatedJob = jobService.updateJob(
                                jobId,
                                request,
                                authentication.getName());

                return ResponseEntity.ok(updatedJob);
        }

        @PutMapping("/{jobId}/close")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<JobResponse> closeJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                JobResponse job = jobService.closeJob(
                                jobId,
                                authentication.getName());

                return ResponseEntity.ok(job);
        }

        @PatchMapping("/{jobId}/status")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<JobResponse> updateStatus(
                        @PathVariable Long jobId,
                        @Valid @RequestBody JobLifecycleRequest request,
                        Authentication authentication) {
                return ResponseEntity.ok(jobService.updateStatus(
                                jobId, request.status(), authentication.getName()));
        }

        @DeleteMapping("/{jobId}")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<Void> deleteJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {
                jobService.deleteJob(jobId, authentication.getName());
                return ResponseEntity.noContent().build();
        }

        @GetMapping("/search")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<JobResponse>> searchJobs(
                        @RequestParam(required = false) String keyword,
                        @RequestParam(required = false) String location,
                        @RequestParam(required = false) String employmentType,
                        @RequestParam(required = false) String experienceLevel,
                        @RequestParam(required = false) List<String> skills,
                        @RequestParam(required = false) Long resumeId,
                        Authentication authentication) throws IOException {

                List<JobResponse> jobs = jobService.searchJobs(
                                keyword,
                                location,
                                employmentType,
                                experienceLevel,
                                skills,
                                resumeId,
                                authentication.getName());

                return ResponseEntity.ok(jobs);
        }
}
