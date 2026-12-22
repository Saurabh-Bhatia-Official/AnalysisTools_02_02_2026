package com.careerportal.app.service;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobAlert;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.repository.JobAlertRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import java.time.LocalDateTime;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class JobAlertProcessingService {
    private final JobAlertRepository alerts;
    private final JobRepository jobs;
    private final UserRepository users;
    private final JobAlertMatcher matcher;
    private final NotificationService notifications;

    public JobAlertProcessingService(JobAlertRepository alerts, JobRepository jobs,
            UserRepository users, JobAlertMatcher matcher, NotificationService notifications) {
        this.alerts = alerts; this.jobs = jobs; this.users = users;
        this.matcher = matcher; this.notifications = notifications;
    }

    @Transactional
    public void process(Long id) {
        JobAlert alert = alerts.findByIdForUpdate(id).orElse(null);
        if (alert == null || !alert.isActive()) return;
        users.findByIdForUpdate(alert.getUser().getId()).orElseThrow();
        LocalDateTime cutoff = LocalDateTime.now();
        LocalDateTime from = alert.getLastProcessedAt();
        if (from == null) from = cutoff.minusMinutes(1);
        int page = 0;
        while (true) {
            var result = jobs.findByStatusAndPublishedAtGreaterThanEqualAndPublishedAtLessThanEqualOrderByPublishedAtAscIdAsc(
                    JobStatus.PUBLISHED, from, cutoff, PageRequest.of(page, 200));
            for (Job job : result.getContent()) {
                if (matcher.matches(alert, job)) notifications.jobMatched(alert.getUser(), job);
            }
            if (!result.hasNext()) break;
            page++;
        }
        alert.setLastProcessedAt(cutoff);
    }
}
