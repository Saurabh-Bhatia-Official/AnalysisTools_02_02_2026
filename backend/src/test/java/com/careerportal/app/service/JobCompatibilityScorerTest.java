package com.careerportal.app.service;

import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.model.Job;
import org.junit.jupiter.api.Test;
import java.util.List;
import static org.junit.jupiter.api.Assertions.assertEquals;

class JobCompatibilityScorerTest {
    private final JobCompatibilityScorer scorer = new JobCompatibilityScorer();

    @Test
    void scoresSkillsExperienceLocationRoleAndJobTypeTogether() {
        Job job = new Job();
        job.setRequiredSkills("Java, Spring");
        job.setExperienceLevel("5 years");
        job.setLocation("New York");
        job.setTitle("Backend Engineer");
        job.setEmploymentType("Full-time");
        CandidateProfileData profile = new CandidateProfileData(null, null, null, "New York",
                new CandidateProfileData.JobPreferences(List.of("Engineer"), List.of(),
                        List.of("Full-time"), false, null), List.of(),
                List.of(new CandidateProfileData.Experience("Engineer", "Acme", "2021 - 2026", "")),
                List.of());

        assertEquals(100, scorer.score(job, List.of("Java", "Spring"), profile));
        assertEquals(75, scorer.score(job, List.of("Java"), profile));
    }
}
