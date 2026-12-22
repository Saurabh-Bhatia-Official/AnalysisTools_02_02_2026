package com.careerportal.app.repository;

import com.careerportal.app.model.Notification;
import jakarta.persistence.LockModeType;
import java.time.LocalDateTime;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface NotificationRepository extends JpaRepository<Notification, Long> {
    Page<Notification> findByRecipientIdOrderByCreatedAtDescIdDesc(Long recipientId, Pageable pageable);
    long countByRecipientIdAndReadStatusFalse(Long recipientId);
    boolean existsByDeduplicationKey(String deduplicationKey);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select n from Notification n where n.id = :id and n.recipient.id = :recipientId")
    Optional<Notification> findOwnedForUpdate(@Param("id") Long id, @Param("recipientId") Long recipientId);

    @Modifying
    @Query("update Notification n set n.readStatus = true, n.readAt = :now "
            + "where n.recipient.id = :recipientId and n.readStatus = false")
    int markAllRead(@Param("recipientId") Long recipientId, @Param("now") LocalDateTime now);

    int deleteByIdAndRecipientId(Long id, Long recipientId);
    long deleteByRecipientId(Long recipientId);
}
