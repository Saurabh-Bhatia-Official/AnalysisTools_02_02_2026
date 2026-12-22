
package com.careerportal.app.controller;

import com.careerportal.app.dto.AuthResponse;
import com.careerportal.app.dto.ApiMessageResponse;
import com.careerportal.app.dto.EmailRequest;
import com.careerportal.app.dto.LoginRequest;
import com.careerportal.app.dto.OtpRequest;
import com.careerportal.app.dto.RegisterRequest;
import com.careerportal.app.dto.ResetAuthorizationResponse;
import com.careerportal.app.dto.ResetPasswordRequest;
import com.careerportal.app.service.AccountRecoveryService;
import com.careerportal.app.service.AuthService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;
    private final AccountRecoveryService accountRecoveryService;

    public AuthController(
            AuthService authService,
            AccountRecoveryService accountRecoveryService) {
        this.authService = authService;
        this.accountRecoveryService = accountRecoveryService;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(
            @Valid @RequestBody RegisterRequest request) {

        AuthResponse response = authService.register(request);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(response);
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(
            @Valid @RequestBody LoginRequest request) {

        AuthResponse response = authService.login(request);

        return ResponseEntity.ok(response);
    }

    @PostMapping("/verify-email")
    public ResponseEntity<ApiMessageResponse> verifyEmail(
            @Valid @RequestBody OtpRequest request) {
        return ResponseEntity.ok(accountRecoveryService.verifyEmail(
                request.email(), request.otp()));
    }

    @PostMapping("/resend-verification-otp")
    public ResponseEntity<ApiMessageResponse> resendVerificationOtp(
            @Valid @RequestBody EmailRequest request) {
        return ResponseEntity.ok(
                accountRecoveryService.resendEmailVerification(request.email()));
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<ApiMessageResponse> forgotPassword(
            @Valid @RequestBody EmailRequest request) {
        return ResponseEntity.ok(
                accountRecoveryService.requestPasswordReset(request.email()));
    }

    @PostMapping("/verify-reset-otp")
    public ResponseEntity<ResetAuthorizationResponse> verifyResetOtp(
            @Valid @RequestBody OtpRequest request) {
        return ResponseEntity.ok(accountRecoveryService.verifyPasswordResetOtp(
                request.email(), request.otp()));
    }

    @PostMapping("/resend-reset-otp")
    public ResponseEntity<ApiMessageResponse> resendResetOtp(
            @Valid @RequestBody EmailRequest request) {
        return ResponseEntity.ok(
                accountRecoveryService.resendPasswordResetOtp(request.email()));
    }

    @PostMapping("/reset-password")
    public ResponseEntity<ApiMessageResponse> resetPassword(
            @Valid @RequestBody ResetPasswordRequest request) {
        return ResponseEntity.ok(accountRecoveryService.resetPassword(
                request.resetToken(), request.newPassword()));
    }

    @GetMapping("/me")
    public ResponseEntity<AuthResponse.UserData> currentUser(
            Authentication authentication) {

        if (authentication == null || !authentication.isAuthenticated()) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Authentication required");
        }

        return ResponseEntity.ok(
                authService.getCurrentUser(authentication.getName()));
    }
}
