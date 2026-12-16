package com.careerportal.app.dto;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;

import java.util.List;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class JobResponseTest {

    @Test
    void calculatesMatchedAndMissingSkillsWithoutCaseSensitivity() {
        Job job = new Job();
        job.setId(12L);
        job.setTitle("Backend Engineer");
        job.setRequiredSkills("Java, Spring, SQL");
        job.setStatus(JobStatus.PUBLISHED);

        JobResponse response = JobResponse.from(
                job, List.of("JAVA", "spring"), false, null);

        assertEquals(List.of("Java", "Spring"), response.matchedSkills());
        assertEquals(List.of("SQL"), response.missingSkills());
        assertEquals(67.0, response.matchPercentage());
        assertEquals("PUBLISHED", response.status());
    }

    @Test
    void returnsZeroWhenJobHasNoRequiredSkills() {
        Job job = new Job();
        job.setRequiredSkills(null);

        JobResponse response = JobResponse.from(job, List.of("Java"), false, null);

        assertEquals(List.of(), response.matchedSkills());
        assertEquals(List.of(), response.missingSkills());
        assertEquals(0.0, response.matchPercentage());
    }

    @Test
    void ignoresCaseInsensitiveDuplicateRequiredSkills() {
        Job job = new Job();
        job.setRequiredSkills("Java, java, Spring");

        JobResponse response = JobResponse.from(
                job, List.of("JAVA"), false, null);

        assertEquals(List.of("Java"), response.matchedSkills());
        assertEquals(List.of("Spring"), response.missingSkills());
        assertEquals(50.0, response.matchPercentage());
    }
}
