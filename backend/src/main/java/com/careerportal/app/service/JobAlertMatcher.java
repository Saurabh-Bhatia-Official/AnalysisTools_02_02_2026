package com.careerportal.app.service;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobAlert;
import java.util.Arrays;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.stereotype.Component;

@Component
public class JobAlertMatcher {
    public boolean matches(JobAlert alert, Job job) {
        if (!blank(alert.getJobTitle()) && !contains(job.getTitle(), alert.getJobTitle())) return false;
        if (!blank(alert.getLocation()) && !contains(job.getLocation(), alert.getLocation())) return false;
        if (!blank(alert.getJobType()) && !matchesCategory(job.getEmploymentType(), alert.getJobType())) return false;
        if (!blank(alert.getExperienceLevel()) && !matchesCategory(job.getExperienceLevel(), alert.getExperienceLevel())) return false;
        if (!alert.getSkills().isEmpty() && !matchesSkills(alert.getSkills(), job.getRequiredSkills())) return false;
        if (!blank(alert.getKeywords()) && !matchesKeywords(alert.getKeywords(), job)) return false;
        return true;
    }

    private boolean matchesKeywords(String raw, Job job) {
        String haystack = ((value(job.getTitle()) + " " + value(job.getDescription()) + " "
                + value(job.getCompanyName()) + " " + value(job.getRequiredSkills())).toLowerCase(Locale.ROOT));
        return Arrays.stream(raw.split("[,;|]")).map(String::trim).filter(s -> !s.isEmpty())
                .anyMatch(term -> haystack.contains(term.toLowerCase(Locale.ROOT)));
    }

    private boolean matchesSkills(Set<String> requested, String required) {
        Set<String> actual = Arrays.stream(value(required).split("[,;|]")).map(String::trim)
                .filter(s -> !s.isEmpty()).map(s -> s.toLowerCase(Locale.ROOT)).collect(Collectors.toSet());
        return requested.stream().map(s -> s.toLowerCase(Locale.ROOT)).anyMatch(actual::contains);
    }

    private boolean contains(String source, String part) {
        return value(source).toLowerCase(Locale.ROOT).contains(part.toLowerCase(Locale.ROOT));
    }
    private boolean matchesCategory(String actual, String requested) {
        String a = value(actual).toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]", "");
        String r = value(requested).toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]", "");
        return !r.isEmpty() && (a.equals(r) || a.contains(r));
    }
    private boolean blank(String value) { return value == null || value.isBlank(); }
    private String value(String value) { return value == null ? "" : value; }
}
