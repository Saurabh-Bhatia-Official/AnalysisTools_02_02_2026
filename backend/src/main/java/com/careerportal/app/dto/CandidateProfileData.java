package com.careerportal.app.dto;

import java.util.List;

public record CandidateProfileData(
        String avatarUrl,
        String headline,
        String phone,
        String location,
        JobPreferences jobPreferences,
        List<String> skills,
        List<Experience> experiences,
        List<Education> education) {

    public CandidateProfileData {
        jobPreferences = jobPreferences == null
                ? JobPreferences.empty()
                : jobPreferences;
        skills = nonNullItems(skills);
        experiences = nonNullItems(experiences);
        education = nonNullItems(education);
    }

    private static <T> List<T> nonNullItems(List<T> values) {
        return values == null
                ? List.of()
                : values.stream().filter(java.util.Objects::nonNull).toList();
    }

    public static CandidateProfileData empty() {
        return new CandidateProfileData(
                null,
                null,
                null,
                null,
                JobPreferences.empty(),
                List.of(),
                List.of(),
                List.of());
    }

    public record JobPreferences(
            List<String> targetRoles,
            List<String> preferredLocations,
            List<String> jobTypes,
            boolean remoteOnly,
            String minSalary) {

        public JobPreferences {
            targetRoles = nonNullItems(targetRoles);
            preferredLocations = nonNullItems(preferredLocations);
            jobTypes = nonNullItems(jobTypes);
        }

        public static JobPreferences empty() {
            return new JobPreferences(
                    List.of(), List.of(), List.of(), false, null);
        }
    }

    public record Experience(
            String title,
            String company,
            String period,
            String description) {
    }

    public record Education(
            String degree,
            String institution,
            String period,
            String grade) {
    }
}
