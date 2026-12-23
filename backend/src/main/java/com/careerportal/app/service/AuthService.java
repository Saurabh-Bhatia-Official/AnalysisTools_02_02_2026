
package com.careerportal.app.service;

import com.careerportal.app.dto.AuthResponse;
import com.careerportal.app.dto.LoginRequest;
import com.careerportal.app.dto.RegisterRequest;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.security.JwtService;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.DisabledException;
import org.springframework.security.authentication.LockedException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthenticationManager authenticationManager;
    private final UserDetailsService userDetailsService;
    private final JwtService jwtService;
    private final AccountRecoveryService accountRecoveryService;
    private final LoginSessionService loginSessionService;
    private final LoginAttemptService loginAttemptService;

    @Value("${app.admin.invitation-code:}")
    private String adminInvitationCode;

    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            AuthenticationManager authenticationManager,
            UserDetailsService userDetailsService,
            JwtService jwtService,
            AccountRecoveryService accountRecoveryService,
            LoginSessionService loginSessionService,
            LoginAttemptService loginAttemptService) {

        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.authenticationManager = authenticationManager;
        this.userDetailsService = userDetailsService;
        this.jwtService = jwtService;
        this.accountRecoveryService = accountRecoveryService;
        this.loginSessionService = loginSessionService;
        this.loginAttemptService = loginAttemptService;
    }

    @Transactional
    public AuthResponse register(RegisterRequest request) {

        String email = request.getEmail().trim().toLowerCase();

        if (userRepository.existsByEmail(email)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Email is already registered");
        }

        User user = new User();

        user.setName(request.getName().trim());
        user.setEmail(email);
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setEmailVerified(false);

        // Assign role using invitation code
        String invitationCode = request.getInvitationCode();

        if (invitationCode == null || invitationCode.isBlank()) {

            user.setRole(Role.CANDIDATE);

        } else if (adminInvitationCode != null
                && !adminInvitationCode.isBlank()
                && MessageDigest.isEqual(
                        invitationCode.getBytes(StandardCharsets.UTF_8),
                        adminInvitationCode.getBytes(StandardCharsets.UTF_8))) {

            user.setRole(Role.ADMIN);

        } else {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Invalid admin invitation code");
        }

        User savedUser = userRepository.save(user);
        accountRecoveryService.issueEmailVerification(savedUser);

        return new AuthResponse(
                "Registration successful. Verify your email to continue.",
                null,
                savedUser.getId(),
                savedUser.getName(),
                savedUser.getEmail(),
                savedUser.getRole().name());
    }

    public AuthResponse login(LoginRequest request) {

        String email = request.getEmail().trim().toLowerCase();

        loginAttemptService.ensureAllowed(email);
        try {
            authenticationManager.authenticate(
                    new UsernamePasswordAuthenticationToken(
                            email,
                            request.getPassword()));
        } catch (LockedException exception) {
            throw new ResponseStatusException(
                    HttpStatus.TOO_MANY_REQUESTS,
                    "Too many failed sign-in attempts. Try again after the temporary lockout.");
        } catch (DisabledException exception) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Your account has been suspended.");
        } catch (AuthenticationException exception) {
            loginAttemptService.failed(email);
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Invalid email or password");
        }

        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Invalid email or password"));

        if (!user.isEmailVerified()) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Verify your email address before signing in.");
        }

        loginAttemptService.succeeded(email);

        UserDetails userDetails =
                userDetailsService.loadUserByUsername(email);

        LoginSessionService.Tokens tokens = loginSessionService.start(user);

        return new AuthResponse(
                "Login successful",
                tokens.accessToken(),
                tokens.refreshToken(),
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getRole().name());
    }

    @Transactional(readOnly = true)
    public AuthResponse.UserData getCurrentUser(String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Authenticated user no longer exists"));

        return new AuthResponse.UserData(
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getRole().name());
    }
}
