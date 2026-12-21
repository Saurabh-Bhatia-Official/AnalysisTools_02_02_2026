package com.careerportal.app.controller;

import com.careerportal.app.dto.AuthResponse;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtAuthenticationFilter;
import com.careerportal.app.security.JwtService;
import com.careerportal.app.security.SecurityConfig;
import com.careerportal.app.service.AuthService;

import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = {AuthController.class, HealthController.class})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class})
class AuthControllerTest {

    private static final String EMAIL = "candidate@example.com";
    private static final String AUTH_HEADER = "Authorization";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AuthService authService;

    @MockitoBean
    private UserRepository userRepository;

    @MockitoBean
    private PasswordEncoder passwordEncoder;

    @MockitoBean
    private JwtService jwtService;

    @Test
    void loginRemainsPublicAndReturnsExistingAuthResponse() throws Exception {
        when(authService.login(any())).thenReturn(
                new AuthResponse(
                        "Login successful",
                        "access-token",
                        7L,
                        "Alex Candidate",
                        EMAIL,
                        "CANDIDATE"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"email":"candidate@example.com","password":"password"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").value("access-token"))
                .andExpect(jsonPath("$.user.fullName").value("Alex Candidate"));
    }

    @Test
    void registrationRemainsPublicAndReturnsExistingAuthResponse() throws Exception {
        when(authService.register(any())).thenReturn(
                new AuthResponse(
                        "Registration successful",
                        "access-token",
                        7L,
                        "Alex Candidate",
                        EMAIL,
                        "CANDIDATE"));

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Alex Candidate","email":"candidate@example.com","password":"password"}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.token").value("access-token"))
                .andExpect(jsonPath("$.user.fullName").value("Alex Candidate"));
    }

    @Test
    void invalidLoginRequestUsesStandardValidationErrorResponse() throws Exception {
        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"email":"","password":""}
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.error").value("Bad Request"))
                .andExpect(jsonPath("$.message")
                        .value("Request validation failed."));
    }

    @Test
    void currentUserUsesAuthenticatedPrincipalAndDoesNotExposeSecrets() throws Exception {
        User user = candidateUser();
        when(jwtService.extractUsername("valid-token")).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
        when(jwtService.isTokenValid(eq("valid-token"), any(UserDetails.class)))
                .thenReturn(true);
        when(authService.getCurrentUser(EMAIL)).thenReturn(
                new AuthResponse.UserData(7L, "Alex Candidate", EMAIL, "CANDIDATE"));

        mockMvc.perform(get("/api/auth/me")
                        .header(AUTH_HEADER, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.fullName").value("Alex Candidate"))
                .andExpect(jsonPath("$.email").value(EMAIL))
                .andExpect(jsonPath("$.role").value("CANDIDATE"))
                .andExpect(jsonPath("$.password").doesNotExist())
                .andExpect(jsonPath("$.token").doesNotExist());

        verify(authService).getCurrentUser(EMAIL);
    }

    @Test
    void currentUserRejectsMissingTokenWithUnauthorized() throws Exception {
        mockMvc.perform(get("/api/auth/me"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401))
                .andExpect(jsonPath("$.error").value("Unauthorized"))
                .andExpect(jsonPath("$.message")
                        .value("Authentication required."));
    }

    @Test
    void currentUserRejectsInvalidTokenWithUnauthorized() throws Exception {
        when(jwtService.extractUsername("invalid-token"))
                .thenThrow(new IllegalArgumentException("Invalid token"));

        mockMvc.perform(get("/api/auth/me")
                        .header(AUTH_HEADER, "Bearer invalid-token"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void currentUserRejectsExpiredTokenWithUnauthorized() throws Exception {
        when(jwtService.extractUsername("expired-token")).thenReturn(EMAIL);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidateUser()));
        when(jwtService.isTokenValid(eq("expired-token"), any(UserDetails.class)))
                .thenReturn(false);

        mockMvc.perform(get("/api/auth/me")
                        .header(AUTH_HEADER, "Bearer expired-token"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void healthCheckIsPublicAndReturnsOnlyStatus() throws Exception {
        mockMvc.perform(get("/api/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));
    }

    private User candidateUser() {
        User user = new User();
        user.setId(7L);
        user.setName("Alex Candidate");
        user.setEmail(EMAIL);
        user.setPassword("encoded-password");
        user.setRole(Role.CANDIDATE);
        return user;
    }
}
