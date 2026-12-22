package com.careerportal.app.repository;

import com.careerportal.app.model.AuthChallenge;
import com.careerportal.app.model.AuthChallengePurpose;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import jakarta.persistence.LockModeType;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface AuthChallengeRepository extends JpaRepository<AuthChallenge, Long> {

    List<AuthChallenge> findAllByUser_IdAndPurposeAndInvalidatedAtIsNull(
            Long userId, AuthChallengePurpose purpose);

    Optional<AuthChallenge> findFirstByUser_IdAndPurposeOrderByCreatedAtDesc(
            Long userId, AuthChallengePurpose purpose);

    long countByUser_IdAndPurposeAndCreatedAtAfter(
            Long userId, AuthChallengePurpose purpose, LocalDateTime createdAt);

    long countByUser_IdAndPurposeAndResendTrueAndCreatedAtAfter(
            Long userId, AuthChallengePurpose purpose, LocalDateTime createdAt);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select challenge from AuthChallenge challenge join fetch challenge.user "
            + "where challenge.id = :id")
    Optional<AuthChallenge> findByIdForUpdate(@Param("id") Long id);
}
