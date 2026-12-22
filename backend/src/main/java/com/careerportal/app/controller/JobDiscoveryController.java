package com.careerportal.app.controller;

import com.careerportal.app.dto.JobRecommendationResponse;
import com.careerportal.app.dto.PagedResponse;
import com.careerportal.app.dto.TrendingJobResponse;
import com.careerportal.app.service.JobDiscoveryService;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/jobs")
@PreAuthorize("hasRole('CANDIDATE')")
public class JobDiscoveryController {
    private final JobDiscoveryService service;
    public JobDiscoveryController(JobDiscoveryService service) { this.service = service; }

    @GetMapping("/recommendations")
    public PagedResponse<JobRecommendationResponse> recommendations(
            @RequestParam(required = false) Long resumeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) throws java.io.IOException {
        return service.recommendations(auth.getName(), resumeId, page, size);
    }

    @GetMapping("/{jobId}/similar")
    public PagedResponse<JobRecommendationResponse> similar(
            @PathVariable Long jobId,
            @RequestParam(required = false) Long resumeId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) throws java.io.IOException {
        return service.similar(jobId, auth.getName(), resumeId, page, size);
    }

    @GetMapping("/trending")
    public PagedResponse<TrendingJobResponse> trending(
            @RequestParam(defaultValue = "30") int days,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) throws java.io.IOException {
        return service.trending(auth.getName(), days, page, size);
    }
}
