
package com.careerportal.app.repository;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface JobRepository extends JpaRepository<Job, Long> {

        List<Job> findByCreatedById(Long adminId);

        List<Job> findByStatus(JobStatus status);

        List<Job> findByCreatedByIdAndStatus(
                        Long adminId, JobStatus status);

        Optional<Job> findByIdAndCreatedById(
                        Long jobId, Long adminId);

        // Search and filter published jobs
        @Query("""
                        SELECT j FROM Job j
                        WHERE j.status = :status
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
}
