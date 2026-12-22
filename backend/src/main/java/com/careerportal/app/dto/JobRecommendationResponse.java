package com.careerportal.app.dto;

public record JobRecommendationResponse(JobResponse job, int relevanceScore, String reason) { }
