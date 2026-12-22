package com.careerportal.app.controller;

import com.careerportal.app.dto.AccountStatusRequest;
import com.careerportal.app.dto.AdminAuditLogResponse;
import com.careerportal.app.dto.AdminUserResponse;
import com.careerportal.app.dto.JobModerationRequest;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.PagedResponse;
import com.careerportal.app.dto.UserRoleRequest;
import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.service.AdminManagementService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/admin")
@PreAuthorize("hasRole('ADMIN')")
public class AdminController {
    private final AdminManagementService service;
    public AdminController(AdminManagementService service) { this.service = service; }

    @GetMapping("/users")
    public PagedResponse<AdminUserResponse> users(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) Role role,
            @RequestParam(required = false) AccountStatus status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) {
        return service.listUsers(auth.getName(), search, role, status, page, size);
    }

    @PatchMapping("/users/{id}/status")
    public AdminUserResponse updateStatus(@PathVariable Long id,
            @Valid @RequestBody AccountStatusRequest request, Authentication auth) {
        return service.changeUserStatus(id, request.status(), auth.getName());
    }

    @PatchMapping("/users/{id}/role")
    public AdminUserResponse updateRole(@PathVariable Long id,
            @Valid @RequestBody UserRoleRequest request, Authentication auth) {
        return service.changeUserRole(id, request.role(), auth.getName());
    }

    @GetMapping("/jobs")
    public PagedResponse<JobResponse> jobs(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) JobStatus status,
            @RequestParam(required = false) JobModerationStatus moderationStatus,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) {
        return service.listJobs(auth.getName(), search, status, moderationStatus, page, size);
    }

    @PatchMapping("/jobs/{id}/moderation")
    public JobResponse moderateJob(@PathVariable Long id,
            @Valid @RequestBody JobModerationRequest request, Authentication auth) {
        return service.moderateJob(id, request.status(), auth.getName());
    }

    @GetMapping("/audit-logs")
    public PagedResponse<AdminAuditLogResponse> auditLogs(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            Authentication auth) {
        return service.listAuditLogs(auth.getName(), page, size);
    }
}
