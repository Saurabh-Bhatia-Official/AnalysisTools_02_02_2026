package com.careerportal.app.controller;

import com.careerportal.app.dto.AdminUserResponse;
import com.careerportal.app.dto.PagedResponse;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.AdminManagementService;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AdminController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class AdminControllerAuthorizationTest {
    @Autowired MockMvc mockMvc;
    @MockitoBean AdminManagementService service;
    @MockitoBean UserRepository users;
    @MockitoBean PasswordEncoder passwordEncoder;
    @MockitoBean JwtService jwtService;

    @Test void candidateIsDeniedAndAdminCanReachUserManagement() throws Exception {
        authenticate("candidate-token", "candidate@example.com", Role.CANDIDATE);
        mockMvc.perform(get("/api/admin/users")
                        .header("Authorization", "Bearer candidate-token"))
                .andExpect(status().isForbidden());
        verifyNoInteractions(service);

        authenticate("admin-token", "admin@example.com", Role.ADMIN);
        when(service.listUsers(eq("admin@example.com"), isNull(), isNull(), isNull(), eq(0), eq(20)))
                .thenReturn(new PagedResponse<AdminUserResponse>(List.of(), 0, 20, 0, 0, false));
        mockMvc.perform(get("/api/admin/users")
                        .header("Authorization", "Bearer admin-token"))
                .andExpect(status().isOk());
        verify(service).listUsers("admin@example.com", null, null, null, 0, 20);
    }

    private void authenticate(String token, String email, Role role) {
        User user = new User();
        user.setId(role == Role.ADMIN ? 1L : 2L);
        user.setName(role.name());
        user.setEmail(email);
        user.setPassword("encoded");
        user.setRole(role);
        when(jwtService.extractUsername(token)).thenReturn(email);
        when(users.findByEmail(email)).thenReturn(Optional.of(user));
        when(jwtService.isTokenValid(eq(token), any(UserDetails.class), anyInt())).thenReturn(true);
    }
}
