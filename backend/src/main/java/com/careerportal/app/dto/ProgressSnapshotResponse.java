package com.careerportal.app.dto;

import java.time.LocalDateTime;
import java.util.List;

public record ProgressSnapshotResponse(
        List<AnalysisHistoryPoint> analysisHistory,
        List<JobMatchingHistoryPoint> jobMatchingHistory,
        List<ApplicationHistoryItem> applicationHistory,
        List<MonthlyProgressPoint> monthlyMetrics,
        List<CareerMilestone> careerMilestones) {

    public record AnalysisHistoryPoint(
            Long id,
            String resumeFileName,
            double atsScore,
            LocalDateTime analyzedAt) {
    }

    public record JobMatchingHistoryPoint(
            Long id,
            String roleTitle,
            String companyName,
            double matchPercentage,
            LocalDateTime matchedAt) {
    }

    public record ApplicationHistoryItem(
            Long id,
            String jobTitle,
            String companyName,
            String status,
            LocalDateTime appliedAt) {
    }

    public record MonthlyProgressPoint(
            String monthLabel,
            Double averageAtsScore,
            int applicationsCount,
            int interviewsCount) {
    }

    public record CareerMilestone(
            String label,
            double progress,
            String detail) {
    }
}
