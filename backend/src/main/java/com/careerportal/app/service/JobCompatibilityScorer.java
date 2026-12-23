package com.careerportal.app.service;

import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.model.Job;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.springframework.stereotype.Component;

@Component
public class JobCompatibilityScorer {
    private static final Pattern YEARS = Pattern.compile("(\\d+)\\s*(?:\\+\\s*)?(?:years?|yrs?)", Pattern.CASE_INSENSITIVE);
    private static final Pattern PERIOD_YEAR = Pattern.compile("(?:19|20)\\d{2}");

    public int score(Job job, List<String> candidateSkills, CandidateProfileData profile) {
        List<WeightedScore> components = new ArrayList<>();
        List<String> required = JobResponse.parseSkills(job.getRequiredSkills());
        if (!required.isEmpty()) {
            Set<String> skills = normalize(candidateSkills);
            long matches = required.stream().filter(value -> skills.contains(normalized(value))).count();
            components.add(new WeightedScore(matches * 100.0 / required.size(), 50));
        }

        Integer requiredYears = yearsRequired(job.getExperienceLevel());
        if (requiredYears != null) {
            int candidateYears = yearsExperience(profile);
            double fit = requiredYears == 0 ? 100 : Math.min(100, candidateYears * 100.0 / requiredYears);
            components.add(new WeightedScore(fit, 20));
        }

        CandidateProfileData.JobPreferences preferences = profile.jobPreferences();
        List<String> locations = preferences.preferredLocations().isEmpty()
                ? (profile.location() == null ? List.of() : List.of(profile.location()))
                : preferences.preferredLocations();
        boolean remote = contains(job.getLocation(), "remote");
        if (preferences.remoteOnly()) {
            components.add(new WeightedScore(remote ? 100 : 0, 15));
        } else if (!locations.isEmpty()) {
            boolean locationMatch = remote || locations.stream().anyMatch(location ->
                    contains(job.getLocation(), location) || contains(location, job.getLocation()));
            components.add(new WeightedScore(locationMatch ? 100 : 0, 15));
        }

        if (!preferences.targetRoles().isEmpty()) {
            boolean roleMatch = preferences.targetRoles().stream().anyMatch(role ->
                    contains(job.getTitle(), role) || contains(role, job.getTitle()));
            components.add(new WeightedScore(roleMatch ? 100 : 0, 10));
        }
        if (!preferences.jobTypes().isEmpty()) {
            boolean typeMatch = preferences.jobTypes().stream().anyMatch(type ->
                    contains(job.getEmploymentType(), type) || contains(type, job.getEmploymentType()));
            components.add(new WeightedScore(typeMatch ? 100 : 0, 5));
        }
        if (components.isEmpty()) return 0;
        double weighted = components.stream().mapToDouble(c -> c.value * c.weight).sum();
        int weight = components.stream().mapToInt(WeightedScore::weight).sum();
        return (int) Math.round(Math.max(0, Math.min(100, weighted / weight)));
    }

    private Integer yearsRequired(String value) {
        if (value == null || value.isBlank()) return null;
        Matcher matcher = YEARS.matcher(value);
        if (matcher.find()) return Integer.parseInt(matcher.group(1));
        String lower = value.toLowerCase(Locale.ROOT);
        if (lower.contains("intern") || lower.contains("entry") || lower.contains("junior")
                || lower.contains("fresher")) return 0;
        if (lower.contains("senior") || lower.contains("lead")) return 5;
        if (lower.contains("mid") || lower.contains("intermediate")) return 2;
        return null;
    }

    private int yearsExperience(CandidateProfileData profile) {
        int total = 0;
        for (CandidateProfileData.Experience experience : profile.experiences()) {
            if (experience == null || experience.period() == null) continue;
            Matcher matcher = PERIOD_YEAR.matcher(experience.period());
            int start = -1;
            int end = java.time.Year.now().getValue();
            if (matcher.find()) start = Integer.parseInt(matcher.group());
            if (matcher.find()) end = Integer.parseInt(matcher.group());
            if (start >= 1900 && start <= end) total += Math.min(60, end - start);
        }
        return total;
    }

    private Set<String> normalize(List<String> values) {
        return values == null ? Set.of() : values.stream().map(this::normalized)
                .filter(value -> !value.isEmpty()).collect(java.util.stream.Collectors.toSet());
    }
    private String normalized(String value) { return value == null ? "" : value.trim().toLowerCase(Locale.ROOT); }
    private boolean contains(String value, String part) {
        return value != null && part != null && !value.isBlank() && !part.isBlank()
                && value.toLowerCase(Locale.ROOT).contains(part.toLowerCase(Locale.ROOT));
    }
    private record WeightedScore(double value, int weight) { }
}
