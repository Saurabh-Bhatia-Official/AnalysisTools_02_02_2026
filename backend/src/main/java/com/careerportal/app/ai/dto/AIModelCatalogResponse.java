package com.careerportal.app.ai.dto;

import java.util.List;

public record AIModelCatalogResponse(
        String provider,
        String displayName,
        boolean requiresApiKey,
        boolean userKeyConfigured,
        List<String> recommendedModels) { }
