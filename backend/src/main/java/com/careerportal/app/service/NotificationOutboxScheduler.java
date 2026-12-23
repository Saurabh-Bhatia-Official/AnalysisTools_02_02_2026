package com.careerportal.app.service;

import com.careerportal.app.model.NotificationDeliveryStatus;
import com.careerportal.app.repository.NotificationDeliveryRepository;
import java.time.LocalDateTime;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class NotificationOutboxScheduler {
    private final NotificationDeliveryRepository deliveries;
    private final NotificationDeliveryService dispatcher;
    public NotificationOutboxScheduler(NotificationDeliveryRepository deliveries,
            NotificationDeliveryService dispatcher) {
        this.deliveries = deliveries; this.dispatcher = dispatcher;
    }

    @Scheduled(fixedDelayString = "${app.notifications.dispatch-delay-ms:10000}")
    public void dispatchDue() {
        deliveries.findTop25ByStatusAndNextAttemptAtLessThanEqualOrderByCreatedAtAsc(
                NotificationDeliveryStatus.PENDING, LocalDateTime.now()).stream()
                .map(com.careerportal.app.model.NotificationDelivery::getId)
                .forEach(dispatcher::dispatchOne);
    }
}
