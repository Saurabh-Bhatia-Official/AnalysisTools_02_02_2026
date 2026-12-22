package com.careerportal.app.service;

import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.AdminAuditLog;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobModerationStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.AdminAuditLogRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.server.ResponseStatusException;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminManagementServiceTest {
    @Mock UserRepository users;
    @Mock JobRepository jobs;
    @Mock AdminAuditLogRepository audit;

    @Test void deniesCandidateAndProtectsLastActiveAdmin() {
        AdminManagementService service = new AdminManagementService(users, jobs, audit);
        User candidate = user(4L, Role.CANDIDATE);
        when(users.findByEmail("candidate@example.com")).thenReturn(Optional.of(candidate));
        ResponseStatusException denied = assertThrows(ResponseStatusException.class,
                () -> service.listUsers(candidate.getEmail(), null, null, null, 0, 20));
        assertEquals(403, denied.getStatusCode().value());

        User actor = user(1L, Role.ADMIN);
        User target = user(2L, Role.ADMIN);
        when(users.findByEmail("admin@example.com")).thenReturn(Optional.of(actor));
        when(users.lockActiveAdmins()).thenReturn(List.of(target));
        when(users.findByIdForUpdate(2L)).thenReturn(Optional.of(target));
        ResponseStatusException protectedAdmin = assertThrows(ResponseStatusException.class,
                () -> service.changeUserStatus(2L, AccountStatus.SUSPENDED, actor.getEmail()));
        assertEquals(409, protectedAdmin.getStatusCode().value());
        verify(audit, never()).save(any());
    }

    @Test void recordsRoleAndModerationChangesAndBumpsSessionVersion() {
        AdminManagementService service = new AdminManagementService(users, jobs, audit);
        User actor = user(1L, Role.ADMIN);
        User target = user(2L, Role.CANDIDATE);
        when(users.findByEmail(actor.getEmail())).thenReturn(Optional.of(actor));
        when(users.lockActiveAdmins()).thenReturn(List.of(actor));
        when(users.findByIdForUpdate(2L)).thenReturn(Optional.of(target));
        service.changeUserRole(2L, Role.ADMIN, actor.getEmail());
        assertEquals(Role.ADMIN, target.getRole());
        assertEquals(1, target.getTokenVersion());
        verify(audit).save(argThat(entry -> entry.getAction().equals("USER_ROLE_CHANGED")));

        Job job = new Job();
        job.setId(8L);
        when(jobs.findByIdForUpdate(8L)).thenReturn(Optional.of(job));
        service.moderateJob(8L, JobModerationStatus.REJECTED, actor.getEmail());
        assertEquals(JobModerationStatus.REJECTED, job.getModerationStatus());
        verify(audit).save(argThat(entry -> entry.getAction().equals("JOB_MODERATION_CHANGED")));
    }

    @Test void locksActiveAdminsBeforeTargetToKeepConcurrentChangesOrdered() {
        AdminManagementService service = new AdminManagementService(users, jobs, audit);
        User actor = user(1L, Role.ADMIN);
        User target = user(2L, Role.CANDIDATE);
        when(users.findByEmail(actor.getEmail())).thenReturn(Optional.of(actor));
        when(users.lockActiveAdmins()).thenReturn(List.of(actor));
        when(users.findByIdForUpdate(2L)).thenReturn(Optional.of(target));
        service.changeUserRole(2L, Role.ADMIN, actor.getEmail());
        InOrder order = inOrder(users);
        order.verify(users).lockActiveAdmins();
        order.verify(users).findByIdForUpdate(2L);
    }

    private User user(Long id, Role role) {
        User user = new User();
        user.setId(id);
        user.setName("User " + id);
        user.setEmail(role == Role.ADMIN ? "admin@example.com" : "candidate@example.com");
        user.setRole(role);
        user.setAccountStatus(AccountStatus.ACTIVE);
        return user;
    }
}
