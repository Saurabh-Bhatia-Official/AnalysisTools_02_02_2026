
package com.careerportal.app.repository;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.JobModerationStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import java.time.LocalDateTime;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface JobRepository extends JpaRepository<Job, Long> {

        List<Job> findByCreatedById(Long adminId);

        List<Job> findByStatus(JobStatus status);

        Page<Job> findByStatusAndPublishedAtGreaterThanEqualAndPublishedAtLessThanEqualOrderByPublishedAtAscIdAsc(
                        JobStatus status,
                        java.time.LocalDateTime publishedAtFrom,
                        java.time.LocalDateTime publishedAtTo,
                        Pageable pageable);

        List<Job> findByCreatedByIdAndStatus(
                        Long adminId, JobStatus status);

        Optional<Job> findByIdAndCreatedById(
                        Long jobId, Long adminId);

        @Query("select j from Job j where j.status = com.careerportal.app.model.JobStatus.PUBLISHED "
                        + "and (j.moderationStatus = com.careerportal.app.model.JobModerationStatus.APPROVED "
                        + "or j.moderationStatus is null) "
                        + "and (j.expiresAt is null or j.expiresAt > :now) "
                        + "order by j.publishedAt desc, j.id desc")
        List<Job> findEligiblePublishedJobs(@Param("now") LocalDateTime now);

        @Query("select j from Job j where j.id = :jobId "
                        + "and j.status = com.careerportal.app.model.JobStatus.PUBLISHED "
                        + "and (j.moderationStatus = com.careerportal.app.model.JobModerationStatus.APPROVED "
                        + "or j.moderationStatus is null) "
                        + "and (j.expiresAt is null or j.expiresAt > :now)")
        Optional<Job> findEligiblePublishedById(
                        @Param("jobId") Long jobId, @Param("now") LocalDateTime now);

        @Lock(jakarta.persistence.LockModeType.PESSIMISTIC_WRITE)
        @Query("select j from Job j where j.id = :jobId")
        Optional<Job> findByIdForUpdate(@Param("jobId") Long jobId);

        @Query("select j from Job j where "
                        + "(:jobStatus is null or j.status = :jobStatus) and "
                        + "(:moderationStatus is null or j.moderationStatus = :moderationStatus) and "
                        + "(:search is null or :search = '' or "
                        + "lower(j.title) like lower(concat('%', :search, '%')) or "
                        + "lower(j.companyName) like lower(concat('%', :search, '%')) or "
                        + "lower(j.location) like lower(concat('%', :search, '%'))) ")
        Page<Job> searchForModeration(
                        @Param("jobStatus") JobStatus jobStatus,
                        @Param("moderationStatus") JobModerationStatus moderationStatus,
                        @Param("search") String search,
                        Pageable pageable);

        // Search and filter published jobs
        @Query("""
                        SELECT j FROM Job j
                        WHERE j.status = :status
                        AND (j.moderationStatus = com.careerportal.app.model.JobModerationStatus.APPROVED
                             OR j.moderationStatus IS NULL)
                        AND (j.expiresAt IS NULL OR j.expiresAt > CURRENT_TIMESTAMP)
                        AND (
                            :keyword IS NULL OR :keyword = ''
                            OR LOWER(j.title) LIKE LOWER(CONCAT('%', :keyword, '%'))
                            OR LOWER(j.companyName) LIKE LOWER(CONCAT('%', :keyword, '%'))
                            OR LOWER(j.requiredSkills) LIKE LOWER(CONCAT('%', :keyword, '%'))
                        )
                        AND (
                            :location IS NULL OR :location = ''
                            OR LOWER(j.location) LIKE LOWER(CONCAT('%', :location, '%'))
                        )
                        AND (
                            :employmentType IS NULL OR :employmentType = ''
                            OR LOWER(j.employmentType) = LOWER(:employmentType)
                        )
                        AND (
                            :experienceLevel IS NULL OR :experienceLevel = ''
                            OR LOWER(j.experienceLevel) = LOWER(:experienceLevel)
                        )
                        """)
        List<Job> searchPublishedJobs(
                        @Param("status") JobStatus status,
                        @Param("keyword") String keyword,
                        @Param("location") String location,
                        @Param("employmentType") String employmentType,
                        @Param("experienceLevel") String experienceLevel);

        long countByStatus(JobStatus status);

        long countByCreatedById(Long adminId);

        long countByCreatedByIdAndStatus(
                        Long adminId, JobStatus status);

        @Query("select j from Job j where j.status in (com.careerportal.app.model.JobStatus.PUBLISHED, "
                        + "com.careerportal.app.model.JobStatus.PAUSED) and j.expiresAt is not null "
                        + "and j.expiresAt <= :now")
        List<Job> findExpiredActiveJobs(@Param("now") LocalDateTime now);

        long countByStatusAndModerationStatus(JobStatus status,
                        JobModerationStatus moderationStatus);

        long countByModerationStatus(JobModerationStatus moderationStatus);
        long countByCreatedAtBetween(LocalDateTime from, LocalDateTime to);
        long countByStatusAndCreatedAtBetween(JobStatus status, LocalDateTime from, LocalDateTime to);
        long countByModerationStatusAndCreatedAtBetween(JobModerationStatus moderationStatus, LocalDateTime from, LocalDateTime to);

        @Query("select count(j) from Job j where j.status = com.careerportal.app.model.JobStatus.PUBLISHED "
                        + "and (j.moderationStatus = com.careerportal.app.model.JobModerationStatus.APPROVED or j.moderationStatus is null) "
                        + "and (j.expiresAt is null or j.expiresAt > :now)")
        long countActiveJobs(@Param("now") LocalDateTime now);

        @Query("select count(distinct j.createdBy.id) from Job j")
        long countDistinctRecruiters();

        @Query("select count(distinct j.createdBy.id) from Job j where j.createdAt between :from and :to")
        long countDistinctRecruitersBetween(@Param("from") LocalDateTime from, @Param("to") LocalDateTime to);

        @Query("select count(distinct lower(trim(j.companyName))) from Job j where j.companyName is not null and trim(j.companyName) <> ''")
        long countDistinctCompanies();

        @Query("select count(distinct lower(trim(j.companyName))) from Job j where j.companyName is not null and trim(j.companyName) <> '' and j.createdAt between :from and :to")
        long countDistinctCompaniesBetween(@Param("from") LocalDateTime from, @Param("to") LocalDateTime to);
}
