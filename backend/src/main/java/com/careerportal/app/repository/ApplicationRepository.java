
package com.careerportal.app.repository;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.JobModerationStatus;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;

import java.util.List;
import java.util.Optional;
import java.time.LocalDateTime;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

public interface ApplicationRepository
                extends JpaRepository<Application, Long> {

        List<Application> findByCandidateId(Long candidateId);

        boolean existsByCandidateIdAndJobId(
                        Long candidateId, Long jobId);

        Optional<Application> findByCandidateIdAndJobId(
                        Long candidateId, Long jobId);

        List<Application> findByCandidateIdAndJobIdIn(
                        Long candidateId, List<Long> jobIds);

        boolean existsByJobId(Long jobId);
        boolean existsByResumeId(Long resumeId);

        Optional<Application> findByIdAndCandidateId(
                        Long applicationId, Long candidateId);

        @Lock(LockModeType.PESSIMISTIC_WRITE)
        @Query("select application from Application application where application.id = :applicationId")
        Optional<Application> findByIdForUpdate(
                        @Param("applicationId") Long applicationId);

        @Lock(LockModeType.PESSIMISTIC_WRITE)
        @Query("select application from Application application "
                        + "where application.id = :applicationId "
                        + "and application.candidate.id = :candidateId")
        Optional<Application> findByIdAndCandidateIdForUpdate(
                        @Param("applicationId") Long applicationId,
                        @Param("candidateId") Long candidateId);

        List<Application> findByJobCreatedById(Long adminId);

        boolean existsByCandidateIdAndJobCreatedById(
                        Long candidateId,
                        Long adminId);

        long countByCandidateId(Long candidateId);

        long countByJobCreatedById(Long adminId);

        long countByStatus(ApplicationStatus status);
        long countByAnalysisIdIsNotNull();
        long countByAnalysisIdIsNull();
        long countByAppliedAtBetween(LocalDateTime from, LocalDateTime to);
        long countByStatusAndAppliedAtBetween(ApplicationStatus status, LocalDateTime from, LocalDateTime to);
        long countByAnalysisIdIsNotNullAndAppliedAtBetween(LocalDateTime from, LocalDateTime to);
        long countByAnalysisIdIsNullAndAppliedAtBetween(LocalDateTime from, LocalDateTime to);
        List<Application> findTop10ByCandidateIdOrderByAppliedAtDesc(Long candidateId);

        long countByCandidateIdAndStatus(
                        Long candidateId,
                        ApplicationStatus status);

        @Query(value = "select j.id as jobId, count(application.id) as applicationCount "
                        + "from Application application join application.job j "
                        + "where application.appliedAt >= :since and application.status <> :excludedStatus "
                        + "and j.status = :publishedStatus "
                        + "and (j.moderationStatus = :approvedStatus or j.moderationStatus is null) "
                        + "and (j.expiresAt is null or j.expiresAt > :now) "
                        + "group by j.id order by count(application.id) desc, j.id desc",
                countQuery = "select count(distinct j.id) from Application application join application.job j "
                        + "where application.appliedAt >= :since and application.status <> :excludedStatus "
                        + "and j.status = :publishedStatus "
                        + "and (j.moderationStatus = :approvedStatus or j.moderationStatus is null) "
                        + "and (j.expiresAt is null or j.expiresAt > :now)")
        Page<TrendingJobProjection> findTrendingJobs(
                        @Param("since") LocalDateTime since,
                        @Param("now") LocalDateTime now,
                        @Param("excludedStatus") ApplicationStatus excludedStatus,
                        @Param("publishedStatus") JobStatus publishedStatus,
                        @Param("approvedStatus") JobModerationStatus approvedStatus,
                        Pageable pageable);
}
