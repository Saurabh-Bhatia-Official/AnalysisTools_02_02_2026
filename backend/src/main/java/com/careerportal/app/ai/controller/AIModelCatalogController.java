package com.careerportal.app.ai.controller;

import com.careerportal.app.ai.dto.AIModelCatalogResponse;
import com.careerportal.app.ai.model.AIProvider;
import com.careerportal.app.ai.service.AIModelCatalogService;
import java.util.List;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/ai")
public class AIModelCatalogController {
    private final AIModelCatalogService service;

    public AIModelCatalogController(AIModelCatalogService service) {
        this.service = service;
    }

    @GetMapping("/models")
    public ResponseEntity<List<AIModelCatalogResponse>> listModels(
            @RequestParam(required = false) AIProvider provider,
            Authentication authentication) {
        return ResponseEntity.ok(service.listModels(authentication.getName(), provider));
    }
}
