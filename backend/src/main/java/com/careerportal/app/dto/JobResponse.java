package com.careerportal.app.dto;

import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.Job;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

public record JobResponse(
        Long id,
        String title,
        String companyName,
        String location,
        String jobType,
        String workMode,
        String salaryRange,
        Double salaryMin,
        Double salaryMax,
        String description,
        List<String> requiredSkills,
        List<String> matchedSkills,
        List<String> missingSkills,
        double matchPercentage,
        LocalDateTime postedAt,
        boolean isSaved,
        boolean isApplied,
        String applicationStatus,
        String status,
        String experienceLevel,
        String moderationStatus,
        LocalDateTime expiresAt) {

    public JobResponse(Long id, String title, String companyName, String location,
            String jobType, String workMode, String salaryRange, Double salaryMin,
            Double salaryMax, String description, List<String> requiredSkills,
            List<String> matchedSkills, List<String> missingSkills, double matchPercentage,
            LocalDateTime postedAt, boolean isSaved, boolean isApplied,
            String applicationStatus, String status, String experienceLevel) {
        this(id, title, companyName, location, jobType, workMode, salaryRange,
                salaryMin, salaryMax, description, requiredSkills, matchedSkills,
                missingSkills, matchPercentage, postedAt, isSaved, isApplied,
                applicationStatus, status, experienceLevel, null, null);
    }

    public static JobResponse from(
            Job job,
            List<String> candidateSkills,
            boolean isApplied,
            ApplicationStatus applicationStatus) {
        return from(job, candidateSkills, false, isApplied, applicationStatus);
    }

    public static JobResponse from(
            Job job,
            List<String> candidateSkills,
            boolean isSaved,
            boolean isApplied,
            ApplicationStatus applicationStatus) {
        List<String> requiredSkills = parseSkills(job.getRequiredSkills());
        Set<String> normalizedCandidateSkills = candidateSkills == null
                ? Set.of()
                : candidateSkills.stream()
                        .map(JobResponse::normalizeSkill)
                        .filter(skill -> !skill.isEmpty())
                        .collect(Collectors.toSet());

        List<String> matchedSkills = requiredSkills.stream()
                .filter(skill -> normalizedCandidateSkills.contains(normalizeSkill(skill)))
                .toList();
        List<String> missingSkills = requiredSkills.stream()
                .filter(skill -> !normalizedCandidateSkills.contains(normalizeSkill(skill)))
                .toList();
        double matchPercentage = requiredSkills.isEmpty()
                ? 0
                : Math.round(matchedSkills.size() * 100.0 / requiredSkills.size());

        return new JobResponse(
                job.getId(),
                job.getTitle(),
                job.getCompanyName(),
                job.getLocation(),
                job.getEmploymentType(),
                job.getLocation() != null
                                && job.getLocation().toLowerCase(Locale.ROOT).contains("remote")
                        ? "Remote"
                        : "Onsite",
                salaryRange(job.getSalaryMin(), job.getSalaryMax()),
                job.getSalaryMin(),
                job.getSalaryMax(),
                job.getDescription(),
                requiredSkills,
                matchedSkills,
                missingSkills,
                matchPercentage,
                job.getCreatedAt(),
                isSaved,
                isApplied,
                applicationStatus == null ? null : applicationStatus.name(),
                job.getStatus() == null ? null : job.getStatus().name(),
                job.getExperienceLevel(),
                job.getModerationStatus().name(),
                job.getExpiresAt());
    }

    public JobResponse withMatchPercentage(double score) {
        return new JobResponse(id, title, companyName, location, jobType, workMode,
                salaryRange, salaryMin, salaryMax, description, requiredSkills,
                matchedSkills, missingSkills, Math.max(0, Math.min(100, score)), postedAt,
                isSaved, isApplied, applicationStatus, status, experienceLevel,
                moderationStatus, expiresAt);
    }

    public static List<String> parseSkills(String skills) {
        if (skills == null || skills.isBlank()) {
            return List.of();
        }

        Map<String, String> normalizedSkills = new LinkedHashMap<>();
        Arrays.stream(skills.split("[,;|\\r\\n]+"))
                .map(String::trim)
                .filter(skill -> !skill.isEmpty())
                .forEach(skill -> normalizedSkills.putIfAbsent(
                        normalizeSkill(skill), skill));
        return List.copyOf(normalizedSkills.values());
    }

    public static String normalizeSkill(String skill) {
        return skill == null ? "" : skill.trim().toLowerCase(Locale.ROOT);
    }

    private static String salaryRange(Double minimum, Double maximum) {
        if (minimum == null && maximum == null) {
            return null;
        }
        if (minimum == null) {
            return "Up to " + formatSalary(maximum);
        }
        if (maximum == null) {
            return "From " + formatSalary(minimum);
        }
        return formatSalary(minimum) + " - " + formatSalary(maximum);
    }

    private static String formatSalary(Double value) {
        return BigDecimal.valueOf(value).stripTrailingZeros().toPlainString();
    }
}
