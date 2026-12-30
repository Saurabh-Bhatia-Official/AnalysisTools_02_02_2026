package com.careerportal.app.service;

import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.server.ResponseStatusException;

@Service
public class AuthEmailService {

    private final JavaMailSender mailSender;
    private final String mailHost;
    private final String fromAddress;

    public AuthEmailService(
            ObjectProvider<JavaMailSender> mailSenderProvider,
            @Value("${spring.mail.host:}") String mailHost,
            @Value("${app.mail.from:}") String fromAddress) {
        this.mailSender = mailSenderProvider.getIfAvailable();
        this.mailHost = mailHost;
        this.fromAddress = fromAddress;
    }

    public boolean isConfigured() {
        return mailSender != null
                && StringUtils.hasText(mailHost)
                && StringUtils.hasText(fromAddress);
    }

    public void sendPasswordResetOtp(String recipient, String otp) {
        if (!isConfigured()) {
            throw new ResponseStatusException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "Email delivery is not configured.");
        }

        String message = "Your password reset code is " + otp
                + ". It expires in 5 minutes. If you did not request this, you can ignore this email.";
        try {
            MimeMessage mimeMessage = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(mimeMessage, false, "UTF-8");
            helper.setFrom(fromAddress);
            helper.setTo(recipient);
            helper.setSubject("Career Portal password reset code");
            helper.setText(message, false);
            mailSender.send(mimeMessage);
        } catch (MailException | MessagingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "The password reset email could not be delivered.");
        }
    }

}
