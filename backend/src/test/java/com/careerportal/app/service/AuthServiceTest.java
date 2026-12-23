package com.careerportal.app.service;

import com.careerportal.app.dto.AuthResponse;
import com.careerportal.app.dto.LoginRequest;
import com.careerportal.app.dto.RegisterRequest;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AuthServiceTest {

    private static final String EMAIL = "candidate@example.com";

    private UserRepository userRepository;
    private PasswordEncoder passwordEncoder;
    private AuthenticationManager authenticationManager;
    private UserDetailsService userDetailsService;
    private JwtService jwtService;
    private AccountRecoveryService recoveryService;
    private LoginSessionService loginSessionService;
    private LoginAttemptService loginAttemptService;
    private AuthService authService;

    @BeforeEach
    void setUp() {
        userRepository = mock(UserRepository.class);
        passwordEncoder = new BCryptPasswordEncoder(4);
        authenticationManager = mock(AuthenticationManager.class);
        userDetailsService = mock(UserDetailsService.class);
        jwtService = mock(JwtService.class);
        recoveryService = mock(AccountRecoveryService.class);
        loginSessionService = mock(LoginSessionService.class);
        loginAttemptService = mock(LoginAttemptService.class);
        authService = new AuthService(
                userRepository,
                passwordEncoder,
                authenticationManager,
                userDetailsService,
                jwtService,
                recoveryService,
                loginSessionService,
                loginAttemptService);
    }

    @Test
    void registerCreatesUnverifiedAccountAndStartsEmailChallengeWithoutJwt() {
        when(userRepository.existsByEmail(EMAIL)).thenReturn(false);
        when(userRepository.save(any(User.class))).thenAnswer(invocation -> {
            User saved = invocation.getArgument(0);
            saved.setId(7L);
            return saved;
        });
        RegisterRequest request = new RegisterRequest();
        request.setName("Alex Candidate");
        request.setEmail("  " + EMAIL + "  ");
        request.setPassword("candidate-password");

        AuthResponse response = authService.register(request);

        assertNull(response.getToken());
        assertEquals(EMAIL, response.getUser().getEmail());
        assertTrue(response.getMessage().contains("Verify your email"));
        verify(recoveryService).issueEmailVerification(any(User.class));
        verify(userRepository).save(any(User.class));
        verify(userDetailsService, never()).loadUserByUsername(any());
        verify(jwtService, never()).generateToken(any(UserDetails.class), anyInt());
    }

    @Test
    void loginRefusesPasswordCorrectUnverifiedUser() {
        User user = user(false);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
        LoginRequest request = new LoginRequest();
        request.setEmail(EMAIL);
        request.setPassword("candidate-password");

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class, () -> authService.login(request));

        assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
        verify(jwtService, never()).generateToken(any(UserDetails.class), anyInt());
    }

    @Test
    void verifiedUserCanStillLogInAndReceivesExistingJwtResponse() {
        User user = user(true);
        UserDetails details = org.springframework.security.core.userdetails.User
                .withUsername(EMAIL)
                .password(user.getPassword())
                .roles("CANDIDATE")
                .build();
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(user));
        when(userDetailsService.loadUserByUsername(EMAIL)).thenReturn(details);
        when(loginSessionService.start(user)).thenReturn(
                new LoginSessionService.Tokens("login-token", "refresh-token", true));
        LoginRequest request = new LoginRequest();
        request.setEmail(EMAIL);
        request.setPassword("candidate-password");

        AuthResponse response = authService.login(request);

        assertEquals("login-token", response.getToken());
        assertEquals("refresh-token", response.getRefreshToken());
        verify(loginSessionService).start(user);
        assertEquals(EMAIL, response.getUser().getEmail());
        assertFalse(response.getUser().getFullName().isBlank());
    }

    private User user(boolean verified) {
        User user = new User();
        user.setId(7L);
        user.setName("Alex Candidate");
        user.setEmail(EMAIL);
        user.setPassword(passwordEncoder.encode("candidate-password"));
        user.setRole(Role.CANDIDATE);
        user.setEmailVerified(verified);
        return user;
    }
}
