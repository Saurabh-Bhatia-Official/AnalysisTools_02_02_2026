package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.CareerGuidanceResponse;
import com.careerportal.app.ai.dto.GenerateCareerGuidanceRequest;
import com.careerportal.app.ai.service.CareerGuidanceService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/ai/career-guidance")
public class CareerGuidanceController {

    private final CareerGuidanceService careerGuidanceService;

    public CareerGuidanceController(CareerGuidanceService careerGuidanceService) {
        this.careerGuidanceService = careerGuidanceService;
    }

    @PostMapping
    @PreAuthorize("hasRole('CANDIDATE')")
    public ResponseEntity<CareerGuidanceResponse> generateGuidance(
            @Valid @RequestBody GenerateCareerGuidanceRequest request,
            Authentication authentication) {
        return ResponseEntity.ok(careerGuidanceService.generateGuidance(
                authentication.getName(), request));
    }
}
