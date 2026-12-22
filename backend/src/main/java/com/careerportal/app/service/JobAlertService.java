package com.careerportal.app.service;

import com.careerportal.app.dto.JobAlertRequest;
import com.careerportal.app.dto.JobAlertResponse;
import com.careerportal.app.model.JobAlert;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobAlertRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class JobAlertService {
    private final JobAlertRepository alerts;
    private final UserRepository users;
    public JobAlertService(JobAlertRepository alerts, UserRepository users) {
        this.alerts = alerts; this.users = users;
    }

    @Transactional(readOnly = true)
    public List<JobAlertResponse> list(String email) {
        User user = candidate(email);
        return alerts.findByUserIdOrderByCreatedAtDesc(user.getId()).stream()
                .map(JobAlertResponse::from).toList();
    }

    @Transactional
    public JobAlertResponse create(String email, JobAlertRequest request) {
        User user = candidate(email);
        validateCriteria(request);
        JobAlert alert = new JobAlert();
        alert.setUser(user);
        updateFields(alert, request);
        alert.setActive(true);
        return JobAlertResponse.from(alerts.save(alert));
    }

    @Transactional
    public JobAlertResponse update(Long id, String email, JobAlertRequest request) {
        User user = candidate(email);
        validateCriteria(request);
        JobAlert alert = owned(id, user.getId());
        updateFields(alert, request);
        return JobAlertResponse.from(alert);
    }

    @Transactional
    public JobAlertResponse setActive(Long id, String email, boolean active) {
        User user = candidate(email);
        JobAlert alert = owned(id, user.getId());
        if (active && !alert.isActive()) {
            alert.setLastProcessedAt(java.time.LocalDateTime.now());
        }
        alert.setActive(active);
        return JobAlertResponse.from(alert);
    }

    @Transactional
    public void delete(Long id, String email) {
        User user = candidate(email);
        alerts.delete(owned(id, user.getId()));
    }

    private void updateFields(JobAlert alert, JobAlertRequest request) {
        alert.setName(request.name().trim());
        alert.setKeywords(clean(request.keywords()));
        alert.setJobTitle(clean(request.jobTitle()));
        alert.setLocation(clean(request.location()));
        alert.setJobType(clean(request.jobType()));
        alert.setExperienceLevel(clean(request.experienceLevel()));
        Set<String> skills = request.skills() == null ? Set.of() : request.skills().stream()
                .filter(s -> s != null && !s.isBlank()).map(String::trim).collect(Collectors.toSet());
        alert.setSkills(skills);
    }

    private void validateCriteria(JobAlertRequest request) {
        boolean hasCriteria = !blank(request.keywords()) || !blank(request.jobTitle())
                || !blank(request.location()) || !blank(request.jobType())
                || !blank(request.experienceLevel())
                || (request.skills() != null && request.skills().stream().anyMatch(s -> s != null && !s.isBlank()));
        if (!hasCriteria) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "Add at least one job matching preference.");
    }

    private JobAlert owned(Long id, Long userId) {
        return alerts.findOwnedForUpdate(id, userId).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Job alert not found."));
    }
    private User candidate(String email) {
        User user = users.findByEmail(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found."));
        if (user.getRole() != Role.CANDIDATE) throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                "Only candidates can manage job alerts.");
        return user;
    }
    private String clean(String value) { return value == null || value.isBlank() ? null : value.trim(); }
    private boolean blank(String value) { return value == null || value.isBlank(); }
}
