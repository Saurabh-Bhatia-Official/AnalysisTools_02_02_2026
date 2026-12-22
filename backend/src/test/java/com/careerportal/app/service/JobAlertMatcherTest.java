package com.careerportal.app.service;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobAlert;
import java.util.Set;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class JobAlertMatcherTest {
    private final JobAlertMatcher matcher = new JobAlertMatcher();

    @Test void matchesEveryConfiguredFilterAndAnyConfiguredSkill() {
        JobAlert alert = new JobAlert();
        alert.setJobTitle("engineer"); alert.setLocation("Toronto");
        alert.setJobType("Full-time"); alert.setExperienceLevel("Mid");
        alert.setKeywords("Java, backend"); alert.setSkills(Set.of("Java", "SQL"));
        Job job = new Job(); job.setTitle("Backend Engineer"); job.setLocation("Toronto, ON");
        job.setEmploymentType("full-time"); job.setExperienceLevel("mid-level");
        job.setDescription("Build APIs"); job.setRequiredSkills("Java, PostgreSQL");
        assertTrue(matcher.matches(alert, job));
        job.setLocation("Ottawa");
        assertFalse(matcher.matches(alert, job));
    }

    @Test void rejectsWhenAConfiguredSkillOrKeywordDoesNotMatch() {
        JobAlert alert = new JobAlert(); alert.setKeywords("Rust"); alert.setSkills(Set.of("Rust"));
        Job job = new Job(); job.setTitle("Java Engineer"); job.setRequiredSkills("Java");
        assertFalse(matcher.matches(alert, job));
    }
}
