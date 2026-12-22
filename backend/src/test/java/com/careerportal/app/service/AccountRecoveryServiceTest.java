package com.careerportal.app.service;

import com.careerportal.app.dto.ApiMessageResponse;
import com.careerportal.app.dto.ResetAuthorizationResponse;
import com.careerportal.app.model.AuthChallenge;
import com.careerportal.app.model.AuthChallengePurpose;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.AuthChallengeRepository;
import com.careerportal.app.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.eq;
import org.mockito.ArgumentCaptor;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AccountRecoveryServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private static final LocalDateTime NOW = LocalDateTime.of(2026, 12, 22, 10, 0);

    private UserRepository userRepository;
    private AuthChallengeRepository challengeRepository;
    private AuthEmailService emailService;
    private PasswordEncoder passwordEncoder;
    private AccountRecoveryService service;
    private User user;

    @BeforeEach
    void setUp() {
        userRepository = mock(UserRepository.class);
        challengeRepository = mock(AuthChallengeRepository.class);
        emailService = mock(AuthEmailService.class);
        passwordEncoder = new BCryptPasswordEncoder(4);
        Clock clock = Clock.fixed(Instant.parse("2026-12-22T10:00:00Z"), ZoneOffset.UTC);
        service = new AccountRecoveryService(
                userRepository,
                challengeRepository,
                passwordEncoder,
                emailService,
                clock);
        user = new User();
        user.setId(7L);
        user.setName("Alex Candidate");
        user.setEmail(EMAIL);
        user.setPassword(passwordEncoder.encode("old-password"));
        user.setRole(Role.CANDIDATE);
        user.setEmailVerified(false);
        when(userRepository.findByEmailForUpdate(EMAIL)).thenReturn(Optional.of(user));
        when(challengeRepository.save(any(AuthChallenge.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
    }

    @Test
    void emailVerificationAcceptsValidOtpAndMarksOtpUsed() {
        AuthChallenge challenge = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(challenge));

        ApiMessageResponse response = service.verifyEmail(EMAIL, "123456");

        assertTrue(user.isEmailVerified());
        assertEquals(NOW, challenge.getUsedAt());
        assertNotEquals("123456", challenge.getOtpHash());
        assertTrue(response.message().contains("verified"));
        verify(userRepository).save(user);
    }

    @Test
    void incorrectOtpIsRejectedAndAttemptIsRecorded() {
        AuthChallenge challenge = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(challenge));

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class, () -> service.verifyEmail(EMAIL, "000000"));

        assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
        assertEquals(1, challenge.getAttempts());
        assertFalse(user.isEmailVerified());
    }

    @Test
    void expiredAndPreviouslyUsedOtpsAreRejected() {
        AuthChallenge expired = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        expired.setExpiresAt(NOW.minusSeconds(1));
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(expired));

        ResponseStatusException expiredError = assertThrows(
                ResponseStatusException.class, () -> service.verifyEmail(EMAIL, "123456"));
        assertEquals(HttpStatus.BAD_REQUEST, expiredError.getStatusCode());

        AuthChallenge used = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        used.setUsedAt(NOW.minusSeconds(1));
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(used));
        ResponseStatusException usedError = assertThrows(
                ResponseStatusException.class, () -> service.verifyEmail(EMAIL, "123456"));
        assertEquals(HttpStatus.BAD_REQUEST, usedError.getStatusCode());
        assertEquals(expiredError.getReason(), usedError.getReason());
    }

    @Test
    void otpVerificationStopsAfterMaximumAttempts() {
        AuthChallenge challenge = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        challenge.setAttempts(4);
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(challenge));

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class, () -> service.verifyEmail(EMAIL, "000000"));

        assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
        assertEquals("Incorrect or expired verification code.", error.getReason());
        assertEquals(5, challenge.getAttempts());
    }

    @Test
    void resendCooldownAndHourlyLimitAreEnforced() {
        AuthChallenge recent = challenge(AuthChallengePurpose.EMAIL_VERIFICATION, "123456");
        recent.setCreatedAt(NOW.minusSeconds(30));
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION)).thenReturn(Optional.of(recent));

        ApiMessageResponse cooldownResponse = service.resendEmailVerification(EMAIL);
        assertTrue(cooldownResponse.message().contains("If the account needs verification"));
        verify(emailService, never()).sendOtp(any(), any(), anyBoolean());

        recent.setCreatedAt(NOW.minusMinutes(2));
        when(challengeRepository.countByUser_IdAndPurposeAndResendTrueAndCreatedAtAfter(
                7L, AuthChallengePurpose.EMAIL_VERIFICATION, NOW.minusHours(1))).thenReturn(5L);
        ApiMessageResponse limitResponse = service.resendEmailVerification(EMAIL);
        assertEquals(cooldownResponse.message(), limitResponse.message());
    }

    @Test
    void emailVerificationResendDoesNotRevealAccountState() {
        when(userRepository.findByEmailForUpdate("missing@example.com"))
                .thenReturn(Optional.empty());
        ApiMessageResponse activeAccountResponse = service.resendEmailVerification(EMAIL);
        ApiMessageResponse missingAccountResponse =
                service.resendEmailVerification("missing@example.com");

        user.setEmailVerified(true);
        ApiMessageResponse verifiedAccountResponse = service.resendEmailVerification(EMAIL);

        assertEquals(activeAccountResponse.message(), missingAccountResponse.message());
        assertEquals(activeAccountResponse.message(), verifiedAccountResponse.message());
    }

    @Test
    void emailVerificationFailureDoesNotRevealAccountOrChallengeState() {
        when(userRepository.findByEmailForUpdate("missing@example.com"))
                .thenReturn(Optional.empty());
        ResponseStatusException missing = assertThrows(
                ResponseStatusException.class,
                () -> service.verifyEmail("missing@example.com", "000000"));
        ResponseStatusException wrongCode = assertThrows(
                ResponseStatusException.class,
                () -> service.verifyEmail(EMAIL, "000000"));

        user.setEmailVerified(true);
        ResponseStatusException alreadyVerified = assertThrows(
                ResponseStatusException.class,
                () -> service.verifyEmail(EMAIL, "000000"));

        assertEquals(HttpStatus.BAD_REQUEST, missing.getStatusCode());
        assertEquals(missing.getReason(), wrongCode.getReason());
        assertEquals(missing.getReason(), alreadyVerified.getReason());
    }

    @Test
    void forgotPasswordReturnsSameGenericResponseForKnownAndUnknownEmail() {
        when(userRepository.findByEmailForUpdate("missing@example.com"))
                .thenReturn(Optional.empty());
        when(challengeRepository.countByUser_IdAndPurposeAndCreatedAtAfter(
                7L, AuthChallengePurpose.PASSWORD_RESET, NOW.minusHours(1))).thenReturn(0L);
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.PASSWORD_RESET)).thenReturn(Optional.empty());
        when(challengeRepository.findAllByUser_IdAndPurposeAndInvalidatedAtIsNull(
                7L, AuthChallengePurpose.PASSWORD_RESET)).thenReturn(List.of());

        ApiMessageResponse existing = service.requestPasswordReset(EMAIL);
        ApiMessageResponse missing = service.requestPasswordReset("missing@example.com");

        assertEquals(existing.message(), missing.message());
        assertTrue(existing.message().contains("If the email address is registered"));
        ArgumentCaptor<String> otp = ArgumentCaptor.forClass(String.class);
        verify(emailService).sendOtp(eq(EMAIL), otp.capture(), eq(true));
        assertTrue(otp.getValue().matches("\\d{6}"));
        ArgumentCaptor<AuthChallenge> challenge = ArgumentCaptor.forClass(AuthChallenge.class);
        verify(challengeRepository).save(challenge.capture());
        assertNotEquals(otp.getValue(), challenge.getValue().getOtpHash());
        assertTrue(passwordEncoder.matches(
                otp.getValue(), challenge.getValue().getOtpHash()));
    }

    @Test
    void passwordRecoveryVerificationAndResendDoNotRevealUnknownAccounts() {
        when(userRepository.findByEmailForUpdate("missing@example.com"))
                .thenReturn(Optional.empty());
        when(challengeRepository.countByUser_IdAndPurposeAndResendTrueAndCreatedAtAfter(
                7L, AuthChallengePurpose.PASSWORD_RESET, NOW.minusHours(1))).thenReturn(0L);
        when(challengeRepository.countByUser_IdAndPurposeAndCreatedAtAfter(
                7L, AuthChallengePurpose.PASSWORD_RESET, NOW.minusHours(1))).thenReturn(5L);

        ResponseStatusException unknownVerify = assertThrows(
                ResponseStatusException.class,
                () -> service.verifyPasswordResetOtp("missing@example.com", "123456"));
        ResponseStatusException noChallengeVerify = assertThrows(
                ResponseStatusException.class,
                () -> service.verifyPasswordResetOtp(EMAIL, "123456"));
        ApiMessageResponse unknownResend =
                service.resendPasswordResetOtp("missing@example.com");
        ApiMessageResponse rateLimitedResend = service.resendPasswordResetOtp(EMAIL);

        assertEquals(HttpStatus.BAD_REQUEST, unknownVerify.getStatusCode());
        assertEquals(unknownVerify.getReason(), noChallengeVerify.getReason());
        assertEquals(unknownResend.message(), rateLimitedResend.message());
    }

    @Test
    void successfulPasswordResetChangesBcryptPasswordAndRejectsTokenReuse() {
        AuthChallenge challenge = challenge(AuthChallengePurpose.PASSWORD_RESET, "123456");
        ReflectionTestUtils.setField(challenge, "id", 13L);
        when(challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                7L, AuthChallengePurpose.PASSWORD_RESET)).thenReturn(Optional.of(challenge));
        when(challengeRepository.findById(13L)).thenReturn(Optional.of(challenge));
        when(challengeRepository.findByIdForUpdate(13L)).thenReturn(Optional.of(challenge));
        when(userRepository.findByIdForUpdate(7L)).thenReturn(Optional.of(user));

        ResetAuthorizationResponse authorization =
                service.verifyPasswordResetOtp(EMAIL, "123456");
        assertEquals(600, authorization.expiresInSeconds());
        assertTrue(challenge.getResetTokenHash() != null);
        assertFalse(challenge.getResetTokenHash().contains(authorization.resetToken()));

        service.resetPassword(authorization.resetToken(), "new-password");

        assertTrue(passwordEncoder.matches("new-password", user.getPassword()));
        assertFalse(passwordEncoder.matches("old-password", user.getPassword()));
        assertEquals(1, user.getTokenVersion());
        ResponseStatusException reused = assertThrows(
                ResponseStatusException.class,
                () -> service.resetPassword(authorization.resetToken(), "another-password"));
        assertEquals(HttpStatus.BAD_REQUEST, reused.getStatusCode());
    }

    @Test
    void expiredResetAuthorizationIsRejected() {
        AuthChallenge challenge = challenge(AuthChallengePurpose.PASSWORD_RESET, "123456");
        ReflectionTestUtils.setField(challenge, "id", 14L);
        challenge.setUsedAt(NOW.minusMinutes(5));
        challenge.setResetTokenHash(passwordEncoder.encode("secret"));
        challenge.setResetTokenExpiresAt(NOW);
        when(challengeRepository.findById(14L)).thenReturn(Optional.of(challenge));
        when(challengeRepository.findByIdForUpdate(14L)).thenReturn(Optional.of(challenge));
        when(userRepository.findByIdForUpdate(7L)).thenReturn(Optional.of(user));

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.resetPassword("14.secret", "new-password"));
        assertEquals(HttpStatus.BAD_REQUEST, error.getStatusCode());
    }

    private AuthChallenge challenge(AuthChallengePurpose purpose, String otp) {
        AuthChallenge challenge = new AuthChallenge();
        challenge.setUser(user);
        challenge.setPurpose(purpose);
        challenge.setOtpHash(passwordEncoder.encode(otp));
        challenge.setCreatedAt(NOW.minusMinutes(1));
        challenge.setExpiresAt(NOW.plusMinutes(4));
        return challenge;
    }
}
