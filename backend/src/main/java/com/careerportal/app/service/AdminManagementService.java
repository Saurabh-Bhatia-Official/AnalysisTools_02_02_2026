package com.careerportal.app.service;

import com.careerportal.app.dto.AdminAuditLogResponse;
import com.careerportal.app.dto.AdminUserResponse;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.PagedResponse;
import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.AdminAuditLog;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.AdminAuditLogRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AdminManagementService {
    private final UserRepository users;
    private final JobRepository jobs;
    private final AdminAuditLogRepository audit;

    public AdminManagementService(UserRepository users, JobRepository jobs,
            AdminAuditLogRepository audit) {
        this.users = users;
        this.jobs = jobs;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public PagedResponse<AdminUserResponse> listUsers(String actorEmail, String search,
            Role role, AccountStatus status, int page, int size) {
        requireAdmin(actorEmail);
        Page<User> result = users.searchForAdmin(clean(search), role, status,
                pageRequest(page, size, Sort.by(Sort.Direction.DESC, "createdAt").and(Sort.by("id"))));
        return map(result, AdminUserResponse::from);
    }

    @Transactional
    public AdminUserResponse changeUserStatus(Long userId, AccountStatus next,
            String actorEmail) {
        User actor = requireAdmin(actorEmail);
        List<User> activeAdmins = users.lockActiveAdmins();
        User target = users.findByIdForUpdate(userId).orElseThrow(() -> userNotFound());
        if (actor.getId().equals(target.getId()) && next == AccountStatus.SUSPENDED) {
            throw conflict("You cannot suspend your own administrator account.");
        }
        AccountStatus previous = target.getAccountStatus();
        if (previous == next) return AdminUserResponse.from(target);
        if (target.getRole() == Role.ADMIN && previous == AccountStatus.ACTIVE
                && next == AccountStatus.SUSPENDED) {
            protectLastActiveAdmin(activeAdmins);
        }
        target.setAccountStatus(next);
        target.setTokenVersion(target.getTokenVersion() + 1);
        record(actor, "USER_STATUS_CHANGED", "USER", target.getId(),
                previous.name(), next.name(), "Account status changed.");
        return AdminUserResponse.from(target);
    }

    @Transactional
    public AdminUserResponse changeUserRole(Long userId, Role next, String actorEmail) {
        User actor = requireAdmin(actorEmail);
        List<User> activeAdmins = users.lockActiveAdmins();
        User target = users.findByIdForUpdate(userId).orElseThrow(() -> userNotFound());
        if (actor.getId().equals(target.getId())) {
            throw conflict("You cannot change your own administrator role.");
        }
        Role previous = target.getRole();
        if (previous == next) return AdminUserResponse.from(target);
        if (previous == Role.ADMIN && target.isActive() && next != Role.ADMIN) {
            protectLastActiveAdmin(activeAdmins);
        }
        target.setRole(next);
        target.setTokenVersion(target.getTokenVersion() + 1);
        record(actor, "USER_ROLE_CHANGED", "USER", target.getId(),
                previous.name(), next.name(), "Account role changed.");
        return AdminUserResponse.from(target);
    }

    @Transactional(readOnly = true)
    public PagedResponse<JobResponse> listJobs(String actorEmail, String search,
            JobStatus jobStatus, JobModerationStatus moderationStatus, int page, int size) {
        requireAdmin(actorEmail);
        Page<Job> result = jobs.searchForModeration(jobStatus, moderationStatus, clean(search),
                pageRequest(page, size, Sort.by(Sort.Direction.DESC, "createdAt").and(Sort.by("id"))));
        return map(result, job -> JobResponse.from(job, List.of(), false, false, null));
    }

    @Transactional
    public JobResponse moderateJob(Long jobId, JobModerationStatus next, String actorEmail) {
        User actor = requireAdmin(actorEmail);
        Job job = jobs.findByIdForUpdate(jobId).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Job not found."));
        JobModerationStatus previous = job.getModerationStatus();
        if (previous == next) return JobResponse.from(job, List.of(), false, false, null);
        job.setModerationStatus(next);
        record(actor, "JOB_MODERATION_CHANGED", "JOB", job.getId(),
                previous.name(), next.name(), "Job moderation status changed.");
        return JobResponse.from(job, List.of(), false, false, null);
    }

    @Transactional(readOnly = true)
    public PagedResponse<AdminAuditLogResponse> listAuditLogs(String actorEmail,
            int page, int size) {
        requireAdmin(actorEmail);
        return map(audit.findAllByOrderByCreatedAtDescIdDesc(
                pageRequest(page, size, Sort.unsorted())), AdminAuditLogResponse::from);
    }

    private void protectLastActiveAdmin(List<User> activeAdmins) {
        if (activeAdmins.size() <= 1) {
            throw conflict("The last active administrator cannot be suspended or demoted.");
        }
    }

    private void record(User actor, String action, String targetType, Long targetId,
            String previous, String next, String details) {
        AdminAuditLog entry = new AdminAuditLog();
        entry.setActor(actor);
        entry.setAction(action);
        entry.setTargetType(targetType);
        entry.setTargetId(targetId);
        entry.setPreviousValue(previous);
        entry.setNewValue(next);
        entry.setDetails(details);
        audit.save(entry);
    }

    private User requireAdmin(String email) {
        User user = users.findByEmail(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "User not found."));
        if (!user.isActive() || user.getRole() != Role.ADMIN) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Only active administrators can manage users and jobs.");
        }
        return user;
    }

    private <T, R> PagedResponse<R> map(Page<T> source,
            java.util.function.Function<T, R> mapper) {
        return new PagedResponse<>(source.getContent().stream().map(mapper).toList(),
                source.getNumber(), source.getSize(), source.getTotalElements(),
                source.getTotalPages(), source.hasNext());
    }

    private PageRequest pageRequest(int page, int size, Sort sort) {
        return PageRequest.of(Math.max(0, page), Math.max(1, Math.min(100, size)), sort);
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }

    private ResponseStatusException userNotFound() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found.");
    }

    private ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }
}
