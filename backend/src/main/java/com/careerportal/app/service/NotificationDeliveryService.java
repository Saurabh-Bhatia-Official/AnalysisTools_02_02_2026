package com.careerportal.app.service;

import com.careerportal.app.model.DeviceRegistration;
import com.careerportal.app.model.Notification;
import com.careerportal.app.model.NotificationDelivery;
import com.careerportal.app.model.NotificationDeliveryChannel;
import com.careerportal.app.model.NotificationDeliveryStatus;
import com.careerportal.app.repository.DeviceRegistrationRepository;
import com.careerportal.app.repository.NotificationDeliveryRepository;
import java.time.LocalDateTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class NotificationDeliveryService {
    private static final int MAX_ATTEMPTS = 5;
    private final NotificationDeliveryRepository deliveries;
    private final DeviceRegistrationRepository devices;
    private final AuthEmailService emailService;
    private final FirebasePushService pushService;

    public NotificationDeliveryService(NotificationDeliveryRepository deliveries,
            DeviceRegistrationRepository devices, AuthEmailService emailService,
            FirebasePushService pushService) {
        this.deliveries = deliveries;
        this.devices = devices;
        this.emailService = emailService;
        this.pushService = pushService;
    }

    @Transactional
    public void dispatchOne(Long id) {
        NotificationDelivery delivery = deliveries.findByIdForUpdate(id).orElse(null);
        if (delivery == null || delivery.getStatus() != NotificationDeliveryStatus.PENDING) return;
        Notification notification = delivery.getNotification();
        int attempt = delivery.incrementAttempts();
        try {
            if (delivery.getChannel() == NotificationDeliveryChannel.EMAIL) {
                emailService.sendNotificationEmail(delivery.getRecipient().getEmail(),
                        notification.getTitle(), notification.getMessage());
                delivery.markDelivered(LocalDateTime.now());
            } else {
                var activeDevices = devices.findByUserIdAndActiveTrue(delivery.getRecipient().getId());
                if (activeDevices.isEmpty()) {
                    delivery.setLastError("No active push devices registered.");
                    delivery.setStatus(NotificationDeliveryStatus.FAILED);
                    deliveries.save(delivery);
                    return;
                }
                int sentCount = 0;
                int invalidatedCount = 0;
                RuntimeException lastTransientError = null;
                for (DeviceRegistration device : activeDevices) {
                    try {
                        pushService.send(device.getToken(), notification.getTitle(),
                                notification.getMessage(), notification.getRelatedEntityType(),
                                notification.getRelatedEntityId());
                        sentCount++;
                    } catch (FirebasePushService.InvalidPushTokenException invalidToken) {
                        device.setActive(false);
                        devices.save(device);
                        invalidatedCount++;
                    } catch (RuntimeException transientError) {
                        lastTransientError = transientError;
                    }
                }
                if (sentCount > 0) {
                    delivery.markDelivered(LocalDateTime.now());
                } else if (lastTransientError != null) {
                    throw lastTransientError;
                } else if (invalidatedCount == activeDevices.size()) {
                    delivery.setLastError("All registered device tokens were invalid and deactivated.");
                    delivery.setStatus(NotificationDeliveryStatus.FAILED);
                }
            }
        } catch (RuntimeException exception) {
            delivery.setLastError("Delivery attempt failed; provider details were omitted.");
            if (attempt >= MAX_ATTEMPTS) {
                delivery.setStatus(NotificationDeliveryStatus.FAILED);
            } else {
                long delaySeconds = Math.min(3600, 30L << (attempt - 1));
                delivery.setNextAttemptAt(LocalDateTime.now().plusSeconds(delaySeconds));
            }
        }
        deliveries.save(delivery);
    }
}
