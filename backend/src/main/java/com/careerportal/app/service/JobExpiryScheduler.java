package com.careerportal.app.service;

import java.time.LocalDateTime;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class JobExpiryScheduler {
    private final JobService jobs;
    public JobExpiryScheduler(JobService jobs) { this.jobs = jobs; }

    @Scheduled(cron = "${app.jobs.expiry-cron:0 0 * * * *}")
    public void archiveExpiredJobs() {
        jobs.archiveExpiredJobs(LocalDateTime.now());
    }
}
