package com.careerportal.app.service;

import com.careerportal.app.model.DeviceRegistration;
import com.careerportal.app.model.Notification;
import com.careerportal.app.model.NotificationDelivery;
import com.careerportal.app.model.NotificationDeliveryChannel;
import com.careerportal.app.model.NotificationDeliveryStatus;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.DeviceRegistrationRepository;
import com.careerportal.app.repository.NotificationDeliveryRepository;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class NotificationDeliveryServiceTest {

    @Test
    void deactivatesInvalidTokenAndStillDeliversToValidDevice() {
        NotificationDeliveryRepository deliveries = mock(NotificationDeliveryRepository.class);
        DeviceRegistrationRepository devices = mock(DeviceRegistrationRepository.class);
        AuthEmailService emailService = mock(AuthEmailService.class);
        FirebasePushService pushService = mock(FirebasePushService.class);
        NotificationDeliveryService service = new NotificationDeliveryService(
                deliveries, devices, emailService, pushService);

        User recipient = new User();
        recipient.setId(4L);
        Notification notification = new Notification();
        notification.setTitle("Status update");
        notification.setMessage("Shortlisted");
        notification.setRelatedEntityType("APPLICATION");
        notification.setRelatedEntityId(99L);

        NotificationDelivery delivery = new NotificationDelivery();
        delivery.setNotification(notification);
        delivery.setRecipient(recipient);
        delivery.setChannel(NotificationDeliveryChannel.PUSH);

        DeviceRegistration stale = new DeviceRegistration();
        stale.setToken("stale-token");
        stale.setUser(recipient);
        DeviceRegistration valid = new DeviceRegistration();
        valid.setToken("valid-token");
        valid.setUser(recipient);

        when(deliveries.findByIdForUpdate(1L)).thenReturn(Optional.of(delivery));
        when(devices.findByUserIdAndActiveTrue(4L)).thenReturn(List.of(stale, valid));
        doThrow(new FirebasePushService.InvalidPushTokenException("unregistered"))
                .when(pushService).send("stale-token", "Status update", "Shortlisted", "APPLICATION", 99L);

        service.dispatchOne(1L);

        assertFalse(stale.isActive());
        assertEquals(NotificationDeliveryStatus.DELIVERED, delivery.getStatus());
        verify(devices).save(stale);
        verify(pushService).send("valid-token", "Status update", "Shortlisted", "APPLICATION", 99L);
    }

    @Test
    void dispatchServiceSkipsDuplicateOutboxEntries() {
        NotificationDeliveryRepository deliveries = mock(NotificationDeliveryRepository.class);
        DeviceRegistrationRepository devices = mock(DeviceRegistrationRepository.class);
        NotificationDispatchService dispatch = new NotificationDispatchService(deliveries, devices);

        User recipient = new User();
        recipient.setId(7L);
        Notification notification = new Notification();
        ReflectionTestUtils.setField(notification, "id", 12L);
        notification.setRecipient(recipient);

        when(deliveries.existsByNotificationIdAndChannel(12L, NotificationDeliveryChannel.EMAIL))
                .thenReturn(true);
        when(devices.existsByUserIdAndActiveTrue(7L)).thenReturn(true);
        when(deliveries.existsByNotificationIdAndChannel(12L, NotificationDeliveryChannel.PUSH))
                .thenReturn(true);

        dispatch.queue(notification);

        verify(deliveries, never()).save(any(NotificationDelivery.class));
    }
}
