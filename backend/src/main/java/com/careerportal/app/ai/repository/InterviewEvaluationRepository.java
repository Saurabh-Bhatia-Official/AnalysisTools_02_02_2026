package com.careerportal.app.ai.repository;

import com.careerportal.app.ai.model.InterviewEvaluation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface InterviewEvaluationRepository
        extends JpaRepository<InterviewEvaluation, Long> {

    List<InterviewEvaluation> findAllByUser_IdOrderBySubmittedAtDesc(
            Long userId);
}
