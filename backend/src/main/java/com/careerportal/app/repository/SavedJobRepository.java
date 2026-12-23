package com.careerportal.app.repository;

import com.careerportal.app.model.SavedJob;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface SavedJobRepository extends JpaRepository<SavedJob, Long> {

    boolean existsByCandidateIdAndJobId(Long candidateId, Long jobId);

    long countByCandidateId(Long candidateId);

    List<SavedJob> findByCandidateIdOrderBySavedAtDesc(Long candidateId);

    List<SavedJob> findTop5ByCandidateIdOrderBySavedAtDesc(Long candidateId);

    int deleteByCandidateIdAndJobId(Long candidateId, Long jobId);

    int deleteAllByJobId(Long jobId);

    @Modifying
    @Query(
            value = """
                    INSERT INTO saved_jobs (candidate_id, job_id, saved_at)
                    VALUES (:candidateId, :jobId, CURRENT_TIMESTAMP)
                    ON CONFLICT (candidate_id, job_id) DO NOTHING
                    """,
            nativeQuery = true)
    int insertIfAbsent(
            @Param("candidateId") Long candidateId,
            @Param("jobId") Long jobId);

    @Query(
            value = """
                    SELECT job_id
                    FROM saved_jobs
                    WHERE candidate_id = :candidateId
                      AND job_id IN (:jobIds)
                    """,
            nativeQuery = true)
    List<Long> findSavedJobIds(
            @Param("candidateId") Long candidateId,
            @Param("jobIds") List<Long> jobIds);
}
