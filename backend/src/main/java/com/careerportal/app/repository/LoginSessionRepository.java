package com.careerportal.app.repository;

import com.careerportal.app.model.LoginSession;
import jakarta.persistence.LockModeType;
import java.time.LocalDateTime;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface LoginSessionRepository extends JpaRepository<LoginSession, Long> {
    Optional<LoginSession> findBySessionIdAndUserIdAndRevokedAtIsNullAndExpiresAtAfter(
            String sessionId, Long userId, LocalDateTime now);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from LoginSession s where s.sessionId = :sid and s.user.id = :userId")
    Optional<LoginSession> findForUpdate(@Param("sid") String sid, @Param("userId") Long userId);
}
