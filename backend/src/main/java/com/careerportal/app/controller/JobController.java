
package com.careerportal.app.controller;

import com.careerportal.app.dto.JobRequest;
import com.careerportal.app.model.Job;
import com.careerportal.app.service.JobService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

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
        public ResponseEntity<Job> createJob(
                        @Valid @RequestBody JobRequest request,
                        Authentication authentication) {

                Job job = jobService.createJob(
                                request,
                                authentication.getName());

                return ResponseEntity.status(HttpStatus.CREATED).body(job);
        }

        @PutMapping("/{jobId}/publish")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<Job> publishJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                Job job = jobService.publishJob(
                                jobId,
                                authentication.getName());

                return ResponseEntity.ok(job);
        }

        @GetMapping("/published")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<Job>> getPublishedJobs() {
                return ResponseEntity.ok(jobService.getPublishedJobs());
        }

        // ADMIN: Get all jobs created by logged-in ADMIN
        @GetMapping("/my-jobs")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<List<Job>> getMyJobs(
                        Authentication authentication) {

                return ResponseEntity.ok(
                                jobService.getMyJobs(authentication.getName()));
        }

        @GetMapping("/{jobId}")
        @PreAuthorize("hasAnyRole('ADMIN', 'CANDIDATE')")
        public ResponseEntity<Job> getJobById(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                return ResponseEntity.ok(
                                jobService.getJobById(
                                                jobId,
                                                authentication.getName()));
        }

        @PutMapping("/{jobId}")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<Job> updateJob(
                        @PathVariable Long jobId,
                        @Valid @RequestBody JobRequest request,
                        Authentication authentication) {

                Job updatedJob = jobService.updateJob(
                                jobId,
                                request,
                                authentication.getName());

                return ResponseEntity.ok(updatedJob);
        }

        @PutMapping("/{jobId}/close")
        @PreAuthorize("hasRole('ADMIN')")
        public ResponseEntity<Job> closeJob(
                        @PathVariable Long jobId,
                        Authentication authentication) {

                Job job = jobService.closeJob(
                                jobId,
                                authentication.getName());

                return ResponseEntity.ok(job);
        }

        @GetMapping("/search")
        @PreAuthorize("hasRole('CANDIDATE')")
        public ResponseEntity<List<Job>> searchJobs(
                        @RequestParam(required = false) String keyword,
                        @RequestParam(required = false) String location,
                        @RequestParam(required = false) String employmentType,
                        @RequestParam(required = false) String experienceLevel,
                        Authentication authentication) {

                List<Job> jobs = jobService.searchJobs(
                                keyword,
                                location,
                                employmentType,
                                experienceLevel,
                                authentication.getName());

                return ResponseEntity.ok(jobs);
        }
}
