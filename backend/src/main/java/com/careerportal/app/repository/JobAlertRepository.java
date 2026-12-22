package com.careerportal.app.repository;

import com.careerportal.app.model.JobAlert;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface JobAlertRepository extends JpaRepository<JobAlert, Long> {
    List<JobAlert> findByUserIdOrderByCreatedAtDesc(Long userId);
    @Query("select a.id from JobAlert a where a.active = true order by a.id")
    List<Long> findActiveIds();

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from JobAlert a join fetch a.user where a.id = :id")
    Optional<JobAlert> findByIdForUpdate(@Param("id") Long id);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from JobAlert a join fetch a.user where a.id = :id and a.user.id = :userId")
    Optional<JobAlert> findOwnedForUpdate(@Param("id") Long id, @Param("userId") Long userId);
}
