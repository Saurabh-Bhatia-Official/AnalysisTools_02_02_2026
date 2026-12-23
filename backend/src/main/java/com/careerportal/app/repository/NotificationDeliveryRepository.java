package com.careerportal.app.repository;

import com.careerportal.app.model.NotificationDelivery;
import com.careerportal.app.model.NotificationDeliveryStatus;
import jakarta.persistence.LockModeType;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface NotificationDeliveryRepository extends JpaRepository<NotificationDelivery, Long> {
    boolean existsByNotificationIdAndChannel(
            Long notificationId,
            com.careerportal.app.model.NotificationDeliveryChannel channel);
    List<NotificationDelivery> findTop25ByStatusAndNextAttemptAtLessThanEqualOrderByCreatedAtAsc(
            NotificationDeliveryStatus status, LocalDateTime now);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select d from NotificationDelivery d where d.id = :id")
    Optional<NotificationDelivery> findByIdForUpdate(@Param("id") Long id);
}
