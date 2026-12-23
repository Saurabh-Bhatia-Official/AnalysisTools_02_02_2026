package com.careerportal.app.service;

import com.careerportal.app.model.Notification;
import com.careerportal.app.model.NotificationDelivery;
import com.careerportal.app.model.NotificationDeliveryChannel;
import com.careerportal.app.repository.DeviceRegistrationRepository;
import com.careerportal.app.repository.NotificationDeliveryRepository;
import java.time.LocalDateTime;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class NotificationDispatchService {
    private final NotificationDeliveryRepository deliveries;
    private final DeviceRegistrationRepository devices;
    private final UserPreferencesService preferences;

    @Autowired
    public NotificationDispatchService(NotificationDeliveryRepository deliveries,
            DeviceRegistrationRepository devices,
            UserPreferencesService preferences) {
        this.deliveries = deliveries;
        this.devices = devices;
        this.preferences = preferences;
    }

    public NotificationDispatchService(NotificationDeliveryRepository deliveries,
            DeviceRegistrationRepository devices) {
        this(deliveries, devices, null);
    }

    @Transactional
    public void queue(Notification notification) {
        Long recipientId = notification.getRecipient().getId();
        boolean emailEnabled = preferences == null || preferences.isEmailAlertsEnabled(recipientId);
        boolean pushEnabled = preferences == null || preferences.isPushEnabled(recipientId);
        if (emailEnabled) {
            addIfAbsent(notification, NotificationDeliveryChannel.EMAIL);
        }
        if (pushEnabled && devices.existsByUserIdAndActiveTrue(recipientId)) {
            addIfAbsent(notification, NotificationDeliveryChannel.PUSH);
        }
    }

    private void addIfAbsent(Notification notification, NotificationDeliveryChannel channel) {
        if (notification.getId() != null
                && deliveries.existsByNotificationIdAndChannel(notification.getId(), channel)) {
            return;
        }
        NotificationDelivery delivery = new NotificationDelivery();
        delivery.setNotification(notification);
        delivery.setRecipient(notification.getRecipient());
        delivery.setChannel(channel);
        delivery.setNextAttemptAt(LocalDateTime.now());
        deliveries.save(delivery);
    }
}
