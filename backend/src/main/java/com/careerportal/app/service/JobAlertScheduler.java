package com.careerportal.app.service;

import com.careerportal.app.repository.JobAlertRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class JobAlertScheduler {
    private static final Logger log = LoggerFactory.getLogger(JobAlertScheduler.class);
    private final JobAlertRepository alerts;
    private final JobAlertProcessingService processor;
    public JobAlertScheduler(JobAlertRepository alerts, JobAlertProcessingService processor) {
        this.alerts = alerts; this.processor = processor;
    }

    @Scheduled(fixedDelayString = "${app.job-alerts.fixed-delay-ms:60000}",
            initialDelayString = "${app.job-alerts.initial-delay-ms:30000}")
    public void processActiveAlerts() {
        for (Long id : alerts.findActiveIds()) {
            try { processor.process(id); }
            catch (RuntimeException error) { log.warn("Job alert processing failed for alert {}", id, error); }
        }
    }
}
