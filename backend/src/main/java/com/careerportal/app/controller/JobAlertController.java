package com.careerportal.app.controller;

import com.careerportal.app.dto.JobAlertRequest;
import com.careerportal.app.dto.JobAlertResponse;
import com.careerportal.app.dto.JobAlertStatusRequest;
import com.careerportal.app.service.JobAlertService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/job-alerts")
@PreAuthorize("hasRole('CANDIDATE')")
public class JobAlertController {
    private final JobAlertService service;
    public JobAlertController(JobAlertService service) { this.service = service; }

    @GetMapping
    public List<JobAlertResponse> list(Authentication auth) { return service.list(auth.getName()); }

    @PostMapping
    public ResponseEntity<JobAlertResponse> create(@Valid @RequestBody JobAlertRequest request, Authentication auth) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(auth.getName(), request));
    }

    @PutMapping("/{id}")
    public JobAlertResponse update(@PathVariable Long id, @Valid @RequestBody JobAlertRequest request, Authentication auth) {
        return service.update(id, auth.getName(), request);
    }

    @PatchMapping("/{id}/status")
    public JobAlertResponse status(@PathVariable Long id, @Valid @RequestBody JobAlertStatusRequest request, Authentication auth) {
        return service.setActive(id, auth.getName(), request.active());
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id, Authentication auth) {
        service.delete(id, auth.getName());
        return ResponseEntity.noContent().build();
    }
}
