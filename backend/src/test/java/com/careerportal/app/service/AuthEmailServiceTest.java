package com.careerportal.app.service;

import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.support.StaticListableBeanFactory;
import org.springframework.http.HttpStatus;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.web.server.ResponseStatusException;

import java.util.Properties;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AuthEmailServiceTest {

    @Test
    void sendsPasswordResetOtpEmailWithConfiguredSender() throws Exception {
        JavaMailSender mailSender = mock(JavaMailSender.class);
        MimeMessage mimeMessage = new MimeMessage(Session.getInstance(new Properties()));
        ObjectProvider<JavaMailSender> senderProvider = providerFor(mailSender);
        when(mailSender.createMimeMessage()).thenReturn(mimeMessage);
        AuthEmailService service = new AuthEmailService(
                senderProvider, "smtp.gmail.com", "sender@example.com");

        service.sendPasswordResetOtp("candidate@example.com", "042917");

        verify(mailSender).send(mimeMessage);
        assertEquals("candidate@example.com", mimeMessage.getAllRecipients()[0].toString());
        assertEquals("Career Portal password reset code", mimeMessage.getSubject());
        assertTrue(mimeMessage.getContent().toString().contains("042917"));
        assertTrue(mimeMessage.getContent().toString().contains("expires in 5 minutes"));
    }

    @Test
    void refusesToSendWhenMailConfigurationIsMissing() {
        JavaMailSender mailSender = mock(JavaMailSender.class);
        ObjectProvider<JavaMailSender> senderProvider = providerFor(mailSender);
        AuthEmailService service = new AuthEmailService(senderProvider, "", "");

        ResponseStatusException error = assertThrows(
                ResponseStatusException.class,
                () -> service.sendPasswordResetOtp("candidate@example.com", "042917"));

        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, error.getStatusCode());
        verify(mailSender, never()).send(any(MimeMessage.class));
    }

    private ObjectProvider<JavaMailSender> providerFor(JavaMailSender mailSender) {
        StaticListableBeanFactory beanFactory = new StaticListableBeanFactory();
        beanFactory.addBean("mailSender", mailSender);
        return beanFactory.getBeanProvider(JavaMailSender.class);
    }
}
