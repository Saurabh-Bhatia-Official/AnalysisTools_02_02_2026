package com.careerportal.app.ai.repository;

import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface AIResumeAnalysisRepository
        extends JpaRepository<AIResumeAnalysisRecord, Long> {

    List<AIResumeAnalysisRecord> findAllByUser_IdOrderByAnalyzedAtDesc(
            Long userId);

    Optional<AIResumeAnalysisRecord> findByIdAndUser_Id(
            Long id, Long userId);

    boolean existsByResumeIdAndUser_Id(Long resumeId, Long userId);
    long countByUser_Id(Long userId);
    long countByAnalyzedAtBetween(java.time.LocalDateTime from, java.time.LocalDateTime to);
    List<AIResumeAnalysisRecord> findTop5ByUser_IdOrderByAnalyzedAtDesc(Long userId);
}
