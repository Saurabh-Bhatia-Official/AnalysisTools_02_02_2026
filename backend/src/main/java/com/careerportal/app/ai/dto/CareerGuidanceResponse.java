package com.careerportal.app.ai.dto;

import java.time.LocalDateTime;
import java.util.List;

public record CareerGuidanceResponse(
        String targetRole,
        String summary,
        List<CareerPathRecommendation> careerPaths,
        List<SkillGap> skillGaps,
        List<String> recommendedSkills,
        List<RoadmapPhase> learningRoadmap,
        String provider,
        String model,
        LocalDateTime generatedAt) {

    public record CareerPathRecommendation(
            String title,
            String description,
            double fitScore,
            List<String> nextSteps) {
    }

    public record SkillGap(
            String skill,
            String currentLevel,
            String targetLevel,
            String rationale,
            String recommendation) {
    }

    public record RoadmapPhase(
            String title,
            String duration,
            String objective,
            List<String> skills,
            List<String> actions) {
    }
}
