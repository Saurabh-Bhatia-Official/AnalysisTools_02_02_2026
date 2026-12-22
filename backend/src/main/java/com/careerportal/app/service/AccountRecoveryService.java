package com.careerportal.app.service;

import com.careerportal.app.dto.ApiMessageResponse;
import com.careerportal.app.dto.ResetAuthorizationResponse;
import com.careerportal.app.model.AuthChallenge;
import com.careerportal.app.model.AuthChallengePurpose;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.AuthChallengeRepository;
import com.careerportal.app.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.List;
import java.util.Locale;

@Service
public class AccountRecoveryService {

    private static final int MAX_OTP_ATTEMPTS = 5;
    private static final int MAX_RESENDS_PER_HOUR = 5;
    private static final int OTP_LIFETIME_MINUTES = 5;
    private static final int RESEND_COOLDOWN_SECONDS = 60;
    private static final int RESET_TOKEN_LIFETIME_MINUTES = 10;
    private static final Duration RATE_WINDOW = Duration.ofHours(1);
    private static final String GENERIC_VERIFICATION_MESSAGE =
            "If the account needs verification and is eligible, a code will be sent.";
    private static final String GENERIC_RESET_MESSAGE =
            "If the email address is registered and eligible, a password reset code will be sent.";

    private final UserRepository userRepository;
    private final AuthChallengeRepository challengeRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthEmailService authEmailService;
    private final Clock clock;
    private final SecureRandom secureRandom = new SecureRandom();

    public AccountRecoveryService(
            UserRepository userRepository,
            AuthChallengeRepository challengeRepository,
            PasswordEncoder passwordEncoder,
            AuthEmailService authEmailService,
            Clock clock) {
        this.userRepository = userRepository;
        this.challengeRepository = challengeRepository;
        this.passwordEncoder = passwordEncoder;
        this.authEmailService = authEmailService;
        this.clock = clock;
    }

    @Transactional
    public void issueEmailVerification(User user) {
        issueChallenge(user, AuthChallengePurpose.EMAIL_VERIFICATION, false);
    }

    @Transactional(noRollbackFor = ResponseStatusException.class)
    public ApiMessageResponse verifyEmail(String email, String otp) {
        try {
            User user = getLockedUser(email);
            if (user.isEmailVerified()) {
                throw new ResponseStatusException(
                        HttpStatus.CONFLICT, "Email address is already verified.");
            }
            AuthChallenge challenge = latestChallenge(user, AuthChallengePurpose.EMAIL_VERIFICATION);
            verifyOtp(challenge, otp);
            challenge.setUsedAt(now());
            user.setEmailVerified(true);
            challengeRepository.save(challenge);
            userRepository.save(user);
            return new ApiMessageResponse("Email verified successfully. You can now sign in.");
        } catch (ResponseStatusException exception) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Incorrect or expired verification code.");
        }
    }

    @Transactional
    public ApiMessageResponse resendEmailVerification(String email) {
        User user = userRepository.findByEmailForUpdate(normalizeEmail(email)).orElse(null);
        if (user != null && !user.isEmailVerified()) {
            try {
                issueResendChallenge(user, AuthChallengePurpose.EMAIL_VERIFICATION, true);
            } catch (ResponseStatusException exception) {
                if (exception.getStatusCode() != HttpStatus.TOO_MANY_REQUESTS) {
                    throw exception;
                }
            }
        }
        return new ApiMessageResponse(GENERIC_VERIFICATION_MESSAGE);
    }

    @Transactional
    public ApiMessageResponse requestPasswordReset(String email) {
        String normalizedEmail = normalizeEmail(email);
        User user = userRepository.findByEmailForUpdate(normalizedEmail).orElse(null);
        if (user == null || isPasswordResetRateLimited(user)) {
            return new ApiMessageResponse(GENERIC_RESET_MESSAGE);
        }
        issueChallenge(user, AuthChallengePurpose.PASSWORD_RESET, false, true);
        return new ApiMessageResponse(GENERIC_RESET_MESSAGE);
    }

    @Transactional
    public ApiMessageResponse resendPasswordResetOtp(String email) {
        String normalizedEmail = normalizeEmail(email);
        User user = userRepository.findByEmailForUpdate(normalizedEmail).orElse(null);
        if (user == null) {
            return new ApiMessageResponse(GENERIC_RESET_MESSAGE);
        }
        try {
            issueResendChallenge(user, AuthChallengePurpose.PASSWORD_RESET, true);
        } catch (ResponseStatusException exception) {
            if (exception.getStatusCode() == HttpStatus.TOO_MANY_REQUESTS) {
                return new ApiMessageResponse(GENERIC_RESET_MESSAGE);
            }
            throw exception;
        }
        return new ApiMessageResponse(GENERIC_RESET_MESSAGE);
    }

    @Transactional(noRollbackFor = ResponseStatusException.class)
    public ResetAuthorizationResponse verifyPasswordResetOtp(String email, String otp) {
        try {
            User user = getLockedUser(email);
            AuthChallenge challenge = latestChallenge(
                    user, AuthChallengePurpose.PASSWORD_RESET);
            verifyOtp(challenge, otp);

            String secret = newResetSecret();
            LocalDateTime currentTime = now();
            challenge.setUsedAt(currentTime);
            challenge.setResetTokenHash(passwordEncoder.encode(secret));
            challenge.setResetTokenExpiresAt(
                    currentTime.plusMinutes(RESET_TOKEN_LIFETIME_MINUTES));
            challengeRepository.save(challenge);

            return new ResetAuthorizationResponse(
                    "Reset code verified.",
                    challenge.getId() + "." + secret,
                    RESET_TOKEN_LIFETIME_MINUTES * 60L);
        } catch (ResponseStatusException exception) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Incorrect or expired reset code.");
        }
    }

    @Transactional(noRollbackFor = ResponseStatusException.class)
    public ApiMessageResponse resetPassword(String resetToken, String newPassword) {
        if (newPassword == null || newPassword.length() < 8) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Password must be at least 8 characters.");
        }
        TokenParts token = parseResetToken(resetToken);
        AuthChallenge observedChallenge = challengeRepository.findById(token.challengeId())
                .orElseThrow(() -> invalidResetToken());
        User user = userRepository.findByIdForUpdate(observedChallenge.getUser().getId())
                .orElseThrow(() -> invalidResetToken());
        AuthChallenge challenge = challengeRepository.findByIdForUpdate(token.challengeId())
                .orElseThrow(() -> invalidResetToken());
        LocalDateTime currentTime = now();
        if (!challenge.getUser().getId().equals(user.getId())
                || challenge.getPurpose() != AuthChallengePurpose.PASSWORD_RESET
                || challenge.getInvalidatedAt() != null
                || challenge.getResetTokenHash() == null
                || challenge.getResetTokenUsedAt() != null
                || challenge.getResetTokenExpiresAt() == null
                || !currentTime.isBefore(challenge.getResetTokenExpiresAt())
                || !passwordEncoder.matches(token.secret(), challenge.getResetTokenHash())) {
            throw invalidResetToken();
        }

        user.setPassword(passwordEncoder.encode(newPassword));
        user.setTokenVersion(user.getTokenVersion() + 1);
        challenge.setResetTokenUsedAt(currentTime);
        userRepository.save(user);
        challengeRepository.save(challenge);
        return new ApiMessageResponse("Password reset successfully. Please sign in.");
    }

    private void issueResendChallenge(User user, AuthChallengePurpose purpose) {
        issueResendChallenge(user, purpose, false);
    }

    private void issueResendChallenge(
            User user,
            AuthChallengePurpose purpose,
            boolean suppressDeliveryFailure) {
        LocalDateTime currentTime = now();
        long resendCount = challengeRepository
                .countByUser_IdAndPurposeAndResendTrueAndCreatedAtAfter(
                        user.getId(), purpose, currentTime.minus(RATE_WINDOW));
        long requestCount = challengeRepository.countByUser_IdAndPurposeAndCreatedAtAfter(
                user.getId(), purpose, currentTime.minus(RATE_WINDOW));
        boolean rateLimited = purpose == AuthChallengePurpose.PASSWORD_RESET
                ? requestCount >= MAX_RESENDS_PER_HOUR
                : resendCount >= MAX_RESENDS_PER_HOUR;
        if (rateLimited) {
            throw new ResponseStatusException(
                    HttpStatus.TOO_MANY_REQUESTS,
                    "The maximum number of code requests has been reached. Try again later.");
        }
        challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                        user.getId(), purpose)
                .filter(previous -> previous.getCreatedAt()
                        .plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(currentTime))
                .ifPresent(previous -> {
                    throw new ResponseStatusException(
                            HttpStatus.TOO_MANY_REQUESTS,
                            "Please wait 60 seconds before requesting another code.");
                });
        issueChallenge(user, purpose, true, suppressDeliveryFailure);
    }

    private boolean isPasswordResetRateLimited(User user) {
        LocalDateTime currentTime = now();
        long requests = challengeRepository.countByUser_IdAndPurposeAndCreatedAtAfter(
                user.getId(), AuthChallengePurpose.PASSWORD_RESET,
                currentTime.minus(RATE_WINDOW));
        if (requests >= MAX_RESENDS_PER_HOUR) {
            return true;
        }
        return challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                        user.getId(), AuthChallengePurpose.PASSWORD_RESET)
                .map(previous -> previous.getCreatedAt()
                        .plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(currentTime))
                .orElse(false);
    }

    private void issueChallenge(User user, AuthChallengePurpose purpose, boolean resend) {
        issueChallenge(user, purpose, resend, false);
    }

    private void issueChallenge(
            User user,
            AuthChallengePurpose purpose,
            boolean resend,
            boolean suppressDeliveryFailure) {
        LocalDateTime currentTime = now();
        List<AuthChallenge> previousChallenges = challengeRepository
                .findAllByUser_IdAndPurposeAndInvalidatedAtIsNull(user.getId(), purpose);
        previousChallenges.forEach(previous -> previous.setInvalidatedAt(currentTime));
        challengeRepository.saveAll(previousChallenges);

        String otp = String.format(Locale.ROOT, "%06d", secureRandom.nextInt(1_000_000));
        AuthChallenge challenge = new AuthChallenge();
        challenge.setUser(user);
        challenge.setPurpose(purpose);
        challenge.setOtpHash(passwordEncoder.encode(otp));
        challenge.setCreatedAt(currentTime);
        challenge.setExpiresAt(currentTime.plusMinutes(OTP_LIFETIME_MINUTES));
        challenge.setResend(resend);
        challengeRepository.save(challenge);
        try {
            authEmailService.sendOtp(
                    user.getEmail(), otp, purpose == AuthChallengePurpose.PASSWORD_RESET);
        } catch (ResponseStatusException exception) {
            if (!suppressDeliveryFailure) {
                throw exception;
            }
            challenge.setInvalidatedAt(now());
            challengeRepository.save(challenge);
        }
    }

    private void verifyOtp(AuthChallenge challenge, String otp) {
        LocalDateTime currentTime = now();
        if (challenge.getInvalidatedAt() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This code is no longer valid. Request a new code.");
        }
        if (challenge.getUsedAt() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This code has already been used. Request a new code.");
        }
        if (!currentTime.isBefore(challenge.getExpiresAt())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "This code has expired. Request a new code.");
        }
        if (challenge.getAttempts() >= MAX_OTP_ATTEMPTS) {
            throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
                    "Too many incorrect codes. Request a new code.");
        }
        if (!passwordEncoder.matches(otp, challenge.getOtpHash())) {
            challenge.setAttempts(challenge.getAttempts() + 1);
            challengeRepository.save(challenge);
            if (challenge.getAttempts() >= MAX_OTP_ATTEMPTS) {
                throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
                        "Too many incorrect codes. Request a new code.");
            }
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Incorrect code.");
        }
    }

    private AuthChallenge latestChallenge(User user, AuthChallengePurpose purpose) {
        return challengeRepository.findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
                        user.getId(), purpose)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "No active code was found. Request a new code."));
    }

    private User getLockedUser(String email) {
        return userRepository.findByEmailForUpdate(normalizeEmail(email))
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Account was not found."));
    }

    private String normalizeEmail(String email) {
        return email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
    }

    private String newResetSecret() {
        byte[] bytes = new byte[32];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private TokenParts parseResetToken(String token) {
        if (token == null) {
            throw invalidResetToken();
        }
        int separator = token.indexOf('.');
        if (separator <= 0 || separator == token.length() - 1) {
            throw invalidResetToken();
        }
        try {
            long challengeId = Long.parseLong(token.substring(0, separator));
            return new TokenParts(challengeId, token.substring(separator + 1));
        } catch (NumberFormatException exception) {
            throw invalidResetToken();
        }
    }

    private ResponseStatusException invalidResetToken() {
        return new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Reset authorization token is invalid or expired.");
    }

    private LocalDateTime now() {
        return LocalDateTime.now(clock);
    }

    private record TokenParts(long challengeId, String secret) {
    }
}
